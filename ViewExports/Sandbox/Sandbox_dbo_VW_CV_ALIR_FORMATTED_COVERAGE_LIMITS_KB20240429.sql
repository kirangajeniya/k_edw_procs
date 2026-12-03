

CREATE VIEW [dbo].[VW_CV_ALIR_FORMATTED_COVERAGE_LIMITS_KB20240429]
AS

		WITH    lim
          AS ( SELECT  DISTINCT
                        c1.ENTITY_REFERENCE ,
                        CAST(VEHICLE_NO AS INTEGER) AS VEHICLE_NO ,
						c1.AW_IS_CURRENT ,
                        CASE c1.COVERAGE_CODE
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
                        CAST(c1.DEDUCTIBLE AS INTEGER) AS DEDUCTIBLE ,
                        CASE c1.COVERAGE_CODE
							WHEN 'PIP' THEN pip.LIMIT
							ELSE c1.LIMIT
						END AS LIMIT
               FROM     AW_SRC.ca.RT_MIS_CA_ALL_COVERAGES c1
				INNER JOIN AW_SRC.ca.RT_MIS_QUOTE_POLICIES pol ON pol.ENTITY_REFERENCE = c1.ENTITY_REFERENCE
				LEFT JOIN AW_SRC.ca.RT_MIS_COV_CA_PIP pip ON pol.ENTITY_REFERENCE = pip.ENTITY_REFERENCE
										AND c1.GID = pip.GID
               WHERE    c1.COVERAGE_CODE IN ( 'COLL', 'LIAB', 'OTC', 'PIP',
                                              'RENT-COLL', 'RENT-OTC',
                                              'TOWING', 'UIM', 'UM', 'UMPD',
                                              'MEDPAY' )
				AND c1.AW_IS_CURRENT = 1
                -- AND c1.ENTITY_REFERENCE = 'PNACA0000007780007'
				-- AND c1.VEHICLE_NO = 1
				--AND (c1.DATE_DELETED IS NULL
				--	OR (c1.DATE_DELETED IS NOT NULL
				--	AND pol.TRANSACTION_CODE <> '03A'))
				--AND pol.DATE_MODIFIED > GETDATE() - 14
				AND pol.BOOKING_DATE IS NOT NULL
				AND ((c1.limit IS NOT NULL
						OR		pip.limit IS NOT NULL)
						OR		c1.DEDUCTIBLE IS NOT NULL )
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






