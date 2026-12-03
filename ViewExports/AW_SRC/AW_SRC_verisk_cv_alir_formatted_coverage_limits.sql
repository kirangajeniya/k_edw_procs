
CREATE VIEW [verisk].[cv_alir_formatted_coverage_limits]
AS

		WITH    lim
          AS ( SELECT  DISTINCT
                        ENTITY_REFERENCE ,
                        CAST(VEHICLE_NO AS INTEGER) AS VEHICLE_NO ,
						AW_IS_CURRENT ,
                        CASE COVERAGE_CODE
                          WHEN 'COLL' THEN 'COLL'
                          WHEN 'LIAB' THEN 'CBSL'
                          WHEN 'MEDPAY' THEN 'MPAY'
                          WHEN 'OTC' THEN 'COMP'
                          WHEN 'PIP' THEN 'BPIP'
                          WHEN 'UM' THEN 'UMXX'
                          WHEN 'UMPD' THEN 'UMPD'
                          WHEN 'APIP' THEN 'XPIP'
                          WHEN 'RENTAL-VEH' THEN 'RENT'
                          WHEN 'RENTAL-VEH' THEN 'RENT'
                          WHEN 'RENT-OTC' THEN 'RENT'
                          WHEN 'RENT-COLL' THEN 'RENT'
                          WHEN 'TOWING' THEN 'TOWL'
                          WHEN 'TAPES' THEN 'OTHR'
                          WHEN 'SOUND' THEN 'OTHR'
                          WHEN 'GAP-COLL' THEN 'OTHR'
                          WHEN 'UIM' THEN 'OTHR'
                          ELSE 'OTHR'
                        END AS COVERAGE_CODE ,
                        CAST(DEDUCTIBLE AS INTEGER) AS DEDUCTIBLE ,
                        LIMIT
               FROM     AW_SRC.ca.RT_MIS_CA_ALL_COVERAGES c1
               WHERE    c1.COVERAGE_CODE IN ( 'COLL', 'LIAB', 'OTC', 'PIP',
                                              'RENT-COLL', 'RENT-OTC',
                                              'TOWING', 'UIM', 'UM', 'UMPD',
                                              'MEDPAY' )
				AND AW_IS_CURRENT = 1
                        --AND ENTITY_REFERENCE = 'PAUCA0000003810001'
                        --AND VEHICLE_NO = 1
             )

    SELECT  ENTITY_REFERENCE ,
            VEHICLE_NO ,
            COALESCE(STUFF(( SELECT  ',' + [AW_STG].[dbo].[lpad](COALESCE(CAST(DEDUCTIBLE AS VARCHAR(8)),
                                                             ''), '0', 5)
                    FROM    lim a
                    WHERE   b.ENTITY_REFERENCE = a.ENTITY_REFERENCE
                            AND b.VEHICLE_NO = a.VEHICLE_NO
                            AND a.COVERAGE_CODE = 'COLL'
							AND a.AW_IS_CURRENT = 1
                  FOR
                    XML PATH('')
                  ), 1, 1, ''), '00000') COLL_DEDUCTIBLE ,
            COALESCE(STUFF(( SELECT  ',' + [AW_STG].[dbo].[lpad](COALESCE(CAST(DEDUCTIBLE AS VARCHAR(8)),
                                                             ''), '0', 5)
                    FROM    lim a
                    WHERE   b.ENTITY_REFERENCE = a.ENTITY_REFERENCE
                            AND b.VEHICLE_NO = a.VEHICLE_NO
                            AND a.COVERAGE_CODE = 'OTC'
							AND a.AW_IS_CURRENT = 1
                  FOR
                    XML PATH('')
                  ), 1, 1, ''), '00000') OTC_DEDUCTIBLE ,
            AW_STG.dbo.rpad(STUFF(( SELECT  '' + COVERAGE_CODE
                            + [AW_STG].[dbo].[lpad](COALESCE(CAST(LIMIT AS VARCHAR(8)),
                                                             ''), '0', 24)
                    FROM    lim a
                    WHERE   b.ENTITY_REFERENCE = a.ENTITY_REFERENCE
                            AND b.VEHICLE_NO = a.VEHICLE_NO
							AND a.AW_IS_CURRENT = 1
                  FOR
                    XML PATH('')
                  ), 1, 0, ''), ' ', 420) LIMITS
    FROM    lim b
    GROUP BY ENTITY_REFERENCE ,
            VEHICLE_NO




