-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_STG_US_RISK_AUTO


CREATE PROCEDURE [ca].[usp_load_STG_US_RISK_AUTO]
AS	
	/*****************************************************************************
	**		Name:	 
	**		Desc:	
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		?			?					Initial Version
	**		2021-06-29	Colin Daley			Adding to ETL Controller
	**
	******************************************************************************/

SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
SET NOCOUNT ON;

-- SET ANSI_WARNINGS OFF 
DECLARE @vs_process_name VARCHAR(100),
	@vn_last_processed_event_id BIGINT,
	@vn_max_event_id BIGINT,
	@vdt_process_start_datetime DATETIME,
	@vdt_process_end_datetime DATETIME,
	@vn_rows_processed BIGINT,
	@vdt_data_datetime DATETIME,
	@vs_user_message VARCHAR(8000),
	@vn_error INT,
	@vn_error_severity INT,
	@vn_error_state INT,
	@vs_object_name VARCHAR(50);

SET @vn_error = 0;
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
SET @vn_rows_processed = 0;
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

BEGIN TRY
	BEGIN TRANSACTION;

    TRUNCATE TABLE ca.STG_US_RISK_AUTO;

    ;
    WITH    mis
              AS ( SELECT   MPO_POLICY_REFERENCE AS ENTITY_REFERENCE ,
                            MPO_POLICY_TYPE AS POLICY_TYPE ,
                            MCO_LOSS_COST_MULTIPLIER AS LOSS_COST_MULTIPLIER ,
                            MRI_RISK_UNIT_SUB_TYPE AS RISK_SUB_TYPE ,
                            MCO_CTI_COVERAGE_CODE AS COVERAGE_CODE ,
                            MCO_DEDUCTIBLE_CODE_1 AS DEDUCTIBLE_CODE ,
                            MCO_RATING_BASIS AS RATING_BASIS_CODE ,
                            MCO_STATE_EXCEPTION AS STATE_EXCEPTION ,
                            MCO_EXPOSURE AS EXPOSURE ,
                            MRI_RISK_UNIT_NUMBER AS VEHICLE_NO ,
                            aslob.ASLOB AS ASLOB ,
                            MCO_CA_VALUE_PER_RATING_UNIT AS VALUE_PER_RATING_UNIT_CODE ,
                            MCO_RATE_MODIFICATION_FACTOR AS RATING_MODIFICATION_FACTOR
                   FROM     ca.MIS_POLICIES
                            INNER JOIN ca.MIS_COVERAGES cov ON MCO_POLICY_REFERENCE = MPO_POLICY_REFERENCE
                            INNER JOIN ca.MIS_RISKS rsk ON MCO_RISK_REFERENCE = MRI_RISK_REFERENCE
                                                           AND MCO_POLICY_REFERENCE = MRI_POLICY_REFERENCE
                            INNER JOIN ca.MIS_COVERAGES_CA covca ON MCO_CA_POLICY_REFERENCE = MRI_POLICY_REFERENCE
                                                              AND MCO_CA_RISK_REFERENCE = MRI_RISK_REFERENCE
                                                              AND MCO_COVERAGE_REFERENCE = MCO_CA_COVERAGE_REFERENCE
                            INNER JOIN ca.RT_MIS_QUOTE_POLICIES rtpol ON rtpol.ENTITY_REFERENCE = MPO_POLICY_REFERENCE
							LEFT JOIN EDW_PREPROD.aorta.LOOKUP_COVERALL_ASLOB_PREMIUM_TYPE aslob ON cov.MCO_CTI_COVERAGE_CODE = aslob.COVERALL_COVERAGE_TYPE COLLATE DATABASE_DEFAULT
                   WHERE    1 = 1
                            AND MPO_POLICY_QUOTE_INDICATOR = 'P'
                            AND rtpol.BOOKING_DATE IS NOT NULL
                            AND rtpol.ENTITY_TYPE = 'POLICY'
                            AND MPO_DATE_MODIFIED > GETDATE() - 35
                            AND rsk.MRI_RISK_REFERENCE <> '99999'
                 )
        INSERT  INTO ca.STG_US_RISK_AUTO
                ( ENTITY_REFERENCE ,
                  POLICY_NUMBER ,
				  BOOKING_DATE ,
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
                  VEHICLE_SIZE ,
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
                  POLLUTION_LIAB_COV_CODE_STAT ,
                  RATING_IDENTIFICATION_CODE ,
                  TERRORISM_COVERAGE_CODE ,
                  TRANSACTION_TYPE_CODE ,
                  TYPE_OF_RISK_CODE ,
                  ACCOUNTING_DATE ,
                  PREMIUM_TOWN_CODE ,
                  PROPERTY_DAMAGE_LIMIT_CODE ,
                  COMBINED_SINGLE_LIMIT_DISP , 
					  ANTI_THEFT_MASS_CODE,
                  OTHER_THAN_COLLISION_COVERAGE_CODE ,
                  COLLISION_COVERAGE_CODE
                )
                SELECT  DISTINCT
                        pol.ENTITY_REFERENCE AS ENTITY_REFERENCE ,
                        pol.POLICY_NUMBER AS POLICY_NUMBER ,
						pol.BOOKING_DATE AS BOOKING_DATE ,
                        pol.GID AS POLICY_GID ,
                        cov.GID AS COVERAGE_GID ,
                        pol.DATE_CREATED AS POLICY_DATE_CREATED ,
                        pol.DATE_MODIFIED AS POLICY_DATE_MODIFIED ,
                        pol.DISPLAY_POLICY_NUMBER AS DISPLAY_POLICY_NUMBER ,
                        pol.RENEWAL_COUNTER AS RENEWAL_COUNTER ,
                        pol.REVISION_NUMBER AS REVISION_NUMBER ,
                        '???' AS POLICY_TYPE_CD ,
                        veh.VEHICLE_NO AS VEHICLE_NO ,
                        CASE WHEN lobca.COMPOSITE_RATING = 'Y' THEN '0'
							ELSE veh.VIN 
						END AS VIN ,
                        veh.YEAR AS VEHICLE_YEAR ,
                        veh.MAKE AS VEHICLE_MAKE ,
                        veh.MODEL AS VEHICLE_MODEL ,
                        veh.VEHICLE_AGE AS VEHICLE_AGE ,
                        veh.VEHICLE_SIZE AS VEHICLE_SIZE ,
                        CASE WHEN lobca.COMPOSITE_RATING = 'Y' THEN 0
							 WHEN ( veh.YEAR <= 1980 ) THEN 0
                             WHEN ( veh.YEAR > 1980 )
                                  AND ( ( YEAR(GETDATE()) - veh.YEAR ) + 1 ) > 8
                             THEN 9
                             ELSE ( ( YEAR(GETDATE()) - veh.YEAR ) + 1 )
                        END AS AGE_CODE ,
                        veh.USAGE_RADIUS AS VEHICLE_USAGE_RADIUS ,
                        veh.RISK_STATE AS VEHICLE_RISK_STATE ,
                        pol.RISK_STATE AS POLICY_RISK_STATE ,
						CASE
							WHEN lobca.COMPOSITE_RATING = 'Y' AND mis.ASLOB = 212 THEN '0' 
							ELSE veh.ANTI_THEFT_DISCOUNT 
						END AS VEHICLE_ANTI_THEFT_DISCOUNT ,
                        veh.MECH_LIFT_OPT AS VEHICLE_MECH_LIFT_INDICATOR ,
						CASE
							WHEN lobca.COMPOSITE_RATING = 'Y' THEN '999000'
							ELSE veh.CLASSIFICATION_CODE 
						END AS VEHICLE_CLASSIFICATION_CD ,
                        pol.COMPANY_CODE AS COMPANY_CD ,
                        CASE pol.COMPANY_CODE
                          WHEN 'AC' THEN '12525'
                          WHEN 'IC' THEN '13865'
                          WHEN 'NA' THEN '12526'
                          WHEN 'DN' THEN '12699'
                          WHEN 'AU' THEN '12525'
                          ELSE '99999'
                        END AS COMPANY_NUMBER ,      
                        0 AS EXP_RATING_MOD_CD ,
                        pol.EFFECTIVE_DATE AS POLICY_INCEPTION_DATE ,
                        pol.EXPIRATION_DATE AS POLICY_EXPIRATION_DATE ,
                        pol.TRANS_EFFECTIVE_DATE AS TRANSACTION_EFFECTIVE_DATE ,
                        CASE WHEN veh_cov.ORG_COST_NEW >= 90001 AND veh_cov.ORG_COST_NEW < 1000000
                             THEN ROUND(( veh_cov.ORG_COST_NEW / 1000 ), 0)
                                  * 1000
                             ELSE veh_cov.ORG_COST_NEW
                        END AS VEHICLE_COST_NEW ,
                        CASE WHEN lobca.COMPOSITE_RATING = 'Y' AND mis.ASLOB = 212 THEN 0
							 WHEN veh_cov.ORG_COST_NEW >= 90001 AND veh_cov.ORG_COST_NEW < 1000000
                             THEN RIGHT(REPLICATE('0', 3)
                                        + CONVERT(VARCHAR(3), ROUND(veh_cov.ORG_COST_NEW
                                                              / 1000, 0)), 3)
                             ELSE '000'
                        END AS ORIG_COST_NEW_CODE ,
                        veh.TERRITORY_CODE AS VEHICLE_TERRITORY_CD ,
                        veh.TERRITORY AS VEHICLE_TERRITORY ,
                        pol.TRANSACTION_CODE AS TRANSACTION_CD ,
                        pol.TRANSACTION_ACTION AS TRANSACTION_DESC ,
                        CAST(cov.RISK_TYPE AS VARCHAR(256)) AS RISK_TYPE ,
                        '???' AS VALUE_PER_RATING_UNIT_CD ,
                        CASE
							WHEN lobca.COMPOSITE_RATING = 'Y' THEN '0'
							ELSE insd_add.ZIP_CODE 
						END AS INSURED_ZIP_CODE ,
                        CASE
							WHEN lobca.COMPOSITE_RATING = 'Y' THEN 0
							ELSE veh.STAT_ZONE_RATING_CODE 
						END AS ZONE_RATING_CODE ,
                        cov.COVERAGE_CODE AS COVERAGE_CODE ,
                        cov.TRANSACTION_PREMIUM AS TRANSACTION_PREMIUM ,
                        cov.DEDUCTIBLE AS DEDUCTIBLE ,
                        pol.RISK_STATE AS RISK_STATE ,
                        cov.LIMIT ,
                        cov.BI_EACH_OCC_LIMIT ,
                        cov.PROPERTY_DAM_LIMIT ,
                        cov.ZONE_RATED ,
                        cov.BI_EACH_PERSON_LIMIT AS BODILY_INJURY_LIMIT ,
                        cov.PROPERTY_DAM_LIMIT AS PROPERTY_DAMAGE_LIMIT ,
                        CASE WHEN cov.COVERAGE_CODE = 'PIP'
                                  AND covpip.LIMIT_CODE IS NULL
                                  AND ( veh_cov.PERS_INJURY_PROT IS NULL
                                        OR veh_cov.PERS_INJURY_PROT <> 'Y'
                                      ) THEN '00'
                             ELSE covpip.LIMIT_CODE
                        END AS PIP_LIMIT_CODE ,
                        CASE WHEN cov.COVERAGE_CODE = 'UM'
                                  AND covum.LIMIT_CODE IS NULL
                                  AND ( veh_cov.UNINSURED_MOTORIST IS NULL
                                        OR veh_cov.UNINSURED_MOTORIST <> 'Y'
                                      ) THEN '00'
                             ELSE covum.LIMIT_CODE
                        END AS UM_LIMITS_CODE ,
                        CASE WHEN cov.COVERAGE_CODE = 'UIM'
                                  AND covuim.LIMIT_CODE IS NULL
                                  AND ( veh_cov.UNDERINSURED_MOTORIST IS NULL
                                        OR veh_cov.UNDERINSURED_MOTORIST <> 'Y'
                                      ) THEN '00'
                             ELSE covuim.LIMIT_CODE
                        END AS UIM_LIMITS_CODE ,
                        CASE WHEN cov.COVERAGE_CODE = 'MEDPAY'
                                  AND covmedpay.LIMITS_CODE IS NULL
                                  AND ( veh_cov.MEDICAL_PAYMENTS IS NULL
                                        OR veh_cov.MEDICAL_PAYMENTS <> 'Y'
                                      ) THEN '00'
                             ELSE covmedpay.LIMITS_CODE
                        END AS MEDPAY_LIMIT_CODE ,
                        mis.DEDUCTIBLE_CODE AS DEDUCTIBLE_CODE ,
                        mis.RATING_BASIS_CODE AS RATING_BASIS_CODE ,
                        CASE 
							WHEN lobca.COMPOSITE_RATING = 'Y' THEN 0
							ELSE mis.EXPOSURE 
						END AS EXPOSURE ,
                        mis.ASLOB AS ASLOB ,
                        mis.STATE_EXCEPTION AS STATE_EXCEPTION ,
                        CASE WHEN cov.COVERAGE_CODE = 'LIAB' AND liab.COMBINED_SINGLE_LIMIT > 0 THEN 2
                             WHEN cov.COVERAGE_CODE = 'LIAB' AND liab.USE_SPLIT_LIMITS = 'Y' THEN 3
							 WHEN cov.COVERAGE_CODE = 'LIABPD' AND liabpd.COMBINED_SINGLE_LIMIT > 0 THEN 2
                             ELSE -1
                        END AS LIMITS_IDENTIFIER_CODE ,
                        mis.LOSS_COST_MULTIPLIER AS LOSS_COST_MULTIPLIER ,
                        mis.RISK_SUB_TYPE AS RISK_SUB_TYPE ,

                        CASE
							WHEN lobca.COMPOSITE_RATING = 'Y' AND mis.ASLOB IN (193,194) THEN '0'
							ELSE veh.PASS_REST_SYSTEM 
						END AS PASSIVE_RESRTRAINT_DEVICE ,                        
						RIGHT(REPLICATE('0', 3) + CONVERT(VARCHAR(3),CAST(ROUND(cov.SCHEDULE_MOD, 2)* 100 AS INT)),3) AS ALL_OTHER_RATING_MOD_FACT,

                        CASE pol.COMPANY_CODE
                          WHEN 'SI' THEN 121
                          ELSE NULL
                        END AS CAR_ID_CODE ,
                        NULL AS AGG_LIMIT_ID_CODE ,
                        insd.SIC_CODE ,
                        CASE mis.ASLOB
                          WHEN '194' THEN '611'
                          WHEN '193' THEN '615'
                          WHEN '212' THEN '618'
                          ELSE '999'
                        END AS SUBLINE ,
                        'CA' AS POLICY_TYPE_CODE ,
                        pol.TRANS_EFFECTIVE_DATE AS TRANS_EFFECTIVE_DATE ,
                        pol.EXPIRATION_DATE AS TRANS_EXPIRATION_DATE ,
                        CASE WHEN lobca.COMPOSITE_RATING = 'Y' AND mis.ASLOB = 212 THEN 0
							WHEN veh.VEHICLE_TYPE = 'Trucks, Tractors and Trailers'
                             THEN ( CASE WHEN veh_cov.ORG_COST_NEW < 4500
                                         THEN '01'
                                         WHEN veh_cov.ORG_COST_NEW < 6001
                                         THEN '02'
                                         WHEN veh_cov.ORG_COST_NEW < 8001
                                         THEN '03'
                                         WHEN veh_cov.ORG_COST_NEW < 10001
                                         THEN '04'
                                         WHEN veh_cov.ORG_COST_NEW < 15001
                                         THEN '05'
                                         WHEN veh_cov.ORG_COST_NEW < 20001
                                         THEN '06'
                                         WHEN veh_cov.ORG_COST_NEW < 25001
                                         THEN '07'
                                         WHEN veh_cov.ORG_COST_NEW < 40001
                                         THEN '08'
                                         WHEN veh_cov.ORG_COST_NEW < 65001
                                         THEN '10'
                                         WHEN veh_cov.ORG_COST_NEW < 90001
                                         THEN '11'
                                         WHEN veh_cov.ORG_COST_NEW > 90000
                                         THEN '12'
                                    END )
                             WHEN veh.VEHICLE_TYPE = 'Motorcycles'
                             THEN ( CASE WHEN veh_cov.ORG_COST_NEW < 1000
                                         THEN '0'
                                              + CONVERT(VARCHAR(1), ( veh_cov.ORG_COST_NEW
                                                              / 100 ))
                                         WHEN veh_cov.ORG_COST_NEW < 10000
                                         THEN CONVERT(VARCHAR(2), ( veh_cov.ORG_COST_NEW
                                                              / 1000 ))
                                         WHEN veh_cov.ORG_COST_NEW > 9999
                                         THEN '99'
                                    END )
                             ELSE NULL
                        END AS SYMBOL_CODE ,
                        cov.GID AS TRANSACTION_ID ,
                        covpip.RATING_BASIS AS PIP_RATING_BASIS_CODE ,
                        prd.PRODUCER_CODE AS PRODUCER_CODE ,
                        mis.VALUE_PER_RATING_UNIT_CODE AS VALUE_PER_RATING_UNIT_CODE ,                        
						RIGHT(REPLICATE('0', 3) + CONVERT(VARCHAR(3),CAST(ROUND(cov.SCHEDULE_MOD, 2)* 100 AS INT)),3) AS SCHEDULE_RATING_MODIFICATION,
                        CASE
							WHEN lobca.COMPOSITE_RATING = 'Y' AND mis.ASLOB = 212 THEN 0
							ELSE 9 
						END AS PRE_INSURANCE_INSPECTION_ID ,

                        mis.RATING_MODIFICATION_FACTOR AS RATING_MODIFICATION_FACTOR ,
                        CASE veh.SUB_WORK_COMP_ACT
                          WHEN 'Y' THEN 2
                          WHEN 'N' THEN 1
                        END AS PIP_COVERAGE_CODE ,
                        veh.SECONDARY_CLASS_CODE ,
                        CASE acov.POLUTION_LIAB
                          WHEN 'Y' THEN 1
                          WHEN 'N' THEN 0
                        END AS POLLUTION_LIAB_COVERAGE_CODE ,
                        CASE WHEN acov.POLUTION_LIAB = 'N' THEN 0
                             WHEN acov.POLUTION_LIAB = 'Y'
                                  AND veh.SECONDARY_CLASS_CODE = 23 THEN 1
                             WHEN acov.POLUTION_LIAB = 'Y'
                                  AND veh.SECONDARY_CLASS_CODE = 27 THEN 1
                             WHEN acov.POLUTION_LIAB = 'Y' THEN 2
                        END POLLUTION_LIAB_COV_CODE_STAT ,
                        CASE WHEN lobca.IS_EXP_RATING = 'Y'
                                  AND COALESCE(cov.IS_SUB_TO_SCHD_RATING,'N') = 'N'
                                  AND lobca.APPLY_MANUAL_FTR = 'N' THEN 1
                             WHEN lobca.IS_EXP_RATING = 'Y'
                                  AND COALESCE(cov.IS_SUB_TO_SCHD_RATING,'N') = 'Y'
                                  OR ( lobca.APPLY_MANUAL_FTR = 'Y'
                                       AND cov.LIABILITY_MANUAL_FACTOR IS NOT NULL
                                       AND veh_cov.LIABILITY_MANUAL_FTR <> 1.00
                                     ) THEN 7
                             WHEN lobca.IS_EXP_RATING = 'N'
                                  AND COALESCE(cov.IS_SUB_TO_SCHD_RATING,'N') = 'Y'
                                  OR ( lobca.APPLY_MANUAL_FTR = 'Y'
                                       AND cov.LIABILITY_MANUAL_FACTOR IS NOT NULL
                                       AND veh_cov.LIABILITY_MANUAL_FTR <> 1.00
                                     ) THEN 9
                             WHEN lobca.IS_EXP_RATING = 'N'
                                  AND COALESCE(cov.IS_SUB_TO_SCHD_RATING,'N') = 'N'
                                  AND lobca.APPLY_MANUAL_FTR = 'N' THEN 0
                             ELSE -1
                        END AS RATING_IDENTIFICATION_CODE ,
                        lobca.TERRORISM_COVERAGE_CODE ,
                        CASE WHEN pol.TRANSACTION_ACTION = 'convertQuote'
                                  AND pol.RENEWAL_INDICATOR <> 'R' THEN 20 -- New Business
                             WHEN pol.TRANSACTION_ACTION = 'convertQuote'
                                  AND pol.RENEWAL_INDICATOR = 'R' THEN 30 -- Renewal
                             WHEN pol.TRANSACTION_ACTION IN ( 'createPolicy',
                                                              'redoPolicy',
                                                              'redoPostBooking' )
                             THEN 20
                             WHEN pol.TRANSACTION_ACTION IN ( 'renewPolicy' )
                             THEN 30
                             WHEN pol.TRANSACTION_ACTION IN (
                                  'changeExpiration', 'changeEffectiveDate',
                                  'changeNameAddress', 'changeProducer',
                                  'endorsePolicy', 'finalAudit',
                                  'quoteEndorseConvert',
                                  'redoPolicyEndorsement',
                                  'reverseEndorsement' ) THEN 40
                             WHEN pol.TRANSACTION_ACTION IN ( 'cancellation' )
                             THEN 55
                             WHEN pol.TRANSACTION_ACTION IN ( 'reinstatement',
                                                              'reinstatementAudit' )
                             THEN 60
                             WHEN pol.TRANSACTION_ACTION IN ( 'rewrite' )
                             THEN 70
                        END AS TRANSACTION_TYPE_CODE ,
                        CASE acov.NON_OWNED_LIAB
                          WHEN 'Y' THEN 7
                          ELSE 1
                        END AS TYPE_OF_RISK_CODE ,
                        ap.accounting_period_start_date AS ACCOUNTING_DATE ,
                        CASE
							WHEN lobca.COMPOSITE_RATING = 'Y' AND mis.ASLOB IN (194,193,212) THEN '0'
							ELSE veh.TERRITORY_CODE 
						END AS PREMIUM_TOWN_CODE ,
                        '08' AS PROPERTY_DAMAGE_LIMIT_CODE ,
                        liab.COMBINED_SINGLE_LIMIT_DISP , 
						CASE
							WHEN lobca.COMPOSITE_RATING = 'Y' AND mis.ASLOB = 212 THEN '0'
							ELSE COALESCE(matc.MASS_CODE,'?')
						END AS ANTI_THEFT_MASS_CODE,
                        '???' AS OTC_COVERAGE_CODE ,
                        '???' AS COLL_COVERAGE_CODE
                FROM    ca.RT_MIS_QUOTE_POLICIES pol
                        INNER JOIN ca.RT_MIS_CA_ALL_COVERAGES cov ON pol.ENTITY_REFERENCE = cov.ENTITY_REFERENCE
                        INNER JOIN ca.RT_MIS_CA_ADDITIONAL_COVERAGES acov ON pol.ENTITY_REFERENCE = acov.ENTITY_REFERENCE
                        LEFT JOIN ca.rt_MIS_LOB_CA lobca ON pol.ENTITY_REFERENCE = lobca.ENTITY_REFERENCE
                        LEFT JOIN ca.RT_MIS_VEHICLES veh ON pol.ENTITY_REFERENCE = veh.ENTITY_REFERENCE
                                                            AND cov.VEHICLE_NO = veh.VEHICLE_NO
                        LEFT JOIN ca.RT_MIS_INSUREDS insd ON insd.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
                        LEFT JOIN ca.RT_MIS_PRODUCERS prd ON pol.ENTITY_REFERENCE = prd.ENTITY_REFERENCE
                                                             AND PRODUCER_OF_RECORD = 'Y'
                        LEFT JOIN ca.RT_MIS_CA_VEHICLE_COVERAGES veh_cov ON veh.GID = veh_cov.VEHICLE_COVERAGE_INFO
                        LEFT JOIN ca.RT_MIS_INSUREDS ins ON pol.ENTITY_REFERENCE = ins.ENTITY_REFERENCE
                        LEFT JOIN ca.RT_MIS_ADDRESSES insd_add ON insd_add.FK_COLUMN_VALUE = insd.GID
                                                              AND insd_add.FK_COLUMN_NAME = 'INSURED_ADDRESS'
                        LEFT JOIN ca.RT_MIS_ADDRESSES veh_add ON veh_add.FK_COLUMN_VALUE = veh.GID
                                                              AND veh_add.FK_COLUMN_NAME = 'VEHICLE_ADDRESS'
                        LEFT JOIN mis ON pol.ENTITY_REFERENCE = mis.ENTITY_REFERENCE
                                         AND cov.COVERAGE_CODE = mis.COVERAGE_CODE
                                         AND veh.VEHICLE_NO = mis.VEHICLE_NO
                        LEFT JOIN ca.RT_MIS_COV_CA_PIP covpip ON cov.GID = covpip.GID
															  AND covpip.ENTITY_REFERENCE = cov.ENTITY_REFERENCE
                                                              --AND cov.COVERAGE_CODE = 'PIP'
                        LEFT JOIN ca.RT_MIS_COV_CA_UM covum ON cov.GID = covum.GID
															  AND covum.ENTITY_REFERENCE = cov.ENTITY_REFERENCE
                                                              --AND cov.COVERAGE_CODE = 'UM'
                        LEFT JOIN ca.RT_MIS_COV_CA_UIM covuim ON cov.GID = covuim.GID
															  AND covuim.ENTITY_REFERENCE = cov.ENTITY_REFERENCE														
                                                              --AND cov.COVERAGE_CODE = 'UIM'
                        LEFT JOIN ca.RT_MIS_COV_CA_OTC covotc ON cov.GID = covotc.GID
															  AND covotc.ENTITY_REFERENCE = cov.ENTITY_REFERENCE
                                                              --AND cov.COVERAGE_CODE = 'OTC'
                        LEFT JOIN ca.RT_MIS_COV_CA_MED_PAY_AUTO covmedpay ON cov.GID = covmedpay.GID
															  AND covmedpay.ENTITY_REFERENCE = cov.ENTITY_REFERENCE
                                                              --AND cov.COVERAGE_CODE = 'MEDPAY'
                        LEFT JOIN ca.RT_MIS_COV_CA_COLLISION covcoll ON cov.GID = covcoll.GID
															  AND covcoll.ENTITY_REFERENCE = cov.ENTITY_REFERENCE
                                                              --AND cov.COVERAGE_CODE = 'COLL'
                        LEFT JOIN ca.RT_MIS_COV_CA_TOWING_AND_LABOR covtow ON cov.GID = covtow.GID
															  AND covtow.ENTITY_REFERENCE = cov.ENTITY_REFERENCE
                                                              --AND cov.COVERAGE_CODE = 'TOWING'
                        LEFT JOIN ca.RT_MIS_COV_CA_LIABILITY liab ON pol.ENTITY_REFERENCE = liab.ENTITY_REFERENCE
                                                              AND cov.GID = liab.GID
						LEFT JOIN ca.RT_MIS_COV_CA_LIAB_PD liabpd ON pol.ENTITY_REFERENCE = liabpd.ENTITY_REFERENCE
                                                              AND cov.GID = liabpd.GID
                        LEFT JOIN ca.RT_MIS_EXP_RATING_DETAILS erd ON pol.ENTITY_REFERENCE = erd.ENTITY_REFERENCE
                        LEFT JOIN ca.LOOKUP_MASS_ANTI_THEFT_CODE matc ON covotc.ANTI_THEFT_DEVICE_DESC = matc.COVERALL_DESCRIPTION
                        INNER JOIN Insight.dbo.accounting_periods ap ON ap.accounting_period_key = Insight.[dbo].[get_accounting_period_key_from_date](pol.BOOKING_DATE)                        
                        
                WHERE   pol.ENTITY_TYPE = 'POLICY'
                        AND pol.BOOKING_DATE IS NOT NULL
                        AND CONVERT(VARCHAR(10), pol.DATE_MODIFIED, 112) >= CONVERT(VARCHAR(10), GETDATE()- 35, 112)


							
	/*Gather info for etl_controller*/
	SET @vn_rows_processed = ROWCOUNT_BIG();
	SET @vn_last_processed_event_id = SCOPE_IDENTITY();
	SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

	SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id);

	SELECT @vdt_data_datetime = (
			SELECT sql_date
			FROM ETL.dbo.day
			WHERE today = 1
			);

	/*Update etl_controller:*/
	EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
		@pn_rows_processed = @vn_rows_processed,
		@pdt_data_datetime = @vdt_data_datetime,
		@pdt_process_start_datetime = @vdt_process_start_datetime,
		@pdt_process_end_datetime = @vdt_process_end_datetime,
		@pn_error_number = @vn_error,
		@ps_comment = NULL,
		@pn_max_processed_event_id = @vn_max_event_id;

	COMMIT TRANSACTION;
END TRY

BEGIN CATCH
	IF @@TRANCOUNT > 0
	BEGIN
		ROLLBACK TRANSACTION;
	END;

	SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
	SET @vs_user_message = 'Error: Loading destination_table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and ' + CAST(@vn_max_event_id AS VARCHAR) + '.';

	/*Update etl_controller:*/
	EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
		@pn_rows_processed = @vn_rows_processed,
		@pdt_process_start_datetime = @vdt_process_start_datetime,
		@pdt_data_datetime = @vdt_data_datetime,
		@pdt_process_end_datetime = @vdt_process_end_datetime,
		@pn_error_number = @vn_error,
		@ps_comment = @vs_user_message,
		@pn_max_processed_event_id = @vn_max_event_id;

	/*Log error in error_log table */
	EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
		@object_name = @vs_object_name,
		@user_message = @vs_user_message,
		@status = 0,
		@remedy = 'Contact EDW team';

	/*Raise error to SQL Agent*/
	SET @vs_user_message = ERROR_MESSAGE();
	SET @vn_error_severity = ERROR_SEVERITY();
	SET @vn_error_state = ERROR_STATE();

	RAISERROR (
			@vs_user_message,
			@vn_error_severity,
			@vn_error_state
			);
END CATCH; 