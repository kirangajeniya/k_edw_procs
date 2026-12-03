
CREATE VIEW [ca].[VW_LOOKUP_SURCHARGE_TAX_FEE_GL]
AS

SELECT  pol.ENTITY_REFERENCE ,		
        cov.MCO_CTI_COVERAGE_CODE AS coverage_code ,  
		cov.MCO_COVERAGE_PART_REFERENCE ,
		cov.MCO_RISK_REFERENCE ,
		cov.MCO_COVERAGE_REFERENCE ,
		ctyp.AORTA_COVERAGE_CODE ,
		l.mil_source_element_value AS state_code ,
        SUM(cov.MCO_TRANSACTION_PREMIUM) AS cov_amount ,
		stf.Fee ,
		stf.Tax ,
		stf.Surcharge ,
		state_totals.cov_total_amount ,
		CASE WHEN state_totals.cov_total_amount = 0 THEN 0 ELSE (SUM(cov.MCO_TRANSACTION_PREMIUM) / state_totals.cov_total_amount) * stf.Fee END as fee_allocation,
		CASE WHEN state_totals.cov_total_amount = 0 THEN 0 ELSE (SUM(cov.MCO_TRANSACTION_PREMIUM) / state_totals.cov_total_amount) * stf.Tax END as tax_allocation,
		CASE WHEN state_totals.cov_total_amount = 0 THEN 0 ELSE (SUM(cov.MCO_TRANSACTION_PREMIUM) / state_totals.cov_total_amount) * stf.Surcharge END as surcharge_allocation
FROM    ca.VW_MIS_QUOTE_POLICIES pol
        INNER JOIN ca.MIS_COVERAGES cov ON cov.MCO_POLICY_REFERENCE = pol.ENTITY_REFERENCE
        INNER JOIN ca.LOOKUP_COVERALL_AORTA_GL_COVERAGE_MAPPING ctyp ON cov.MCO_CTI_COVERAGE_CODE = ctyp.COVERALL_COVERAGE_CODE
		INNER JOIN ca.MIS_LOOKUPS l ON LEFT(l.MIL_TARGET_ELEMENT_VALUE,2) = cov.MCO_COVERAGE_STATE
		                                                              AND MIL_SOURCE = 'RI'
		                                                              AND l.MIL_SOURCE_ELEMENT_NAME = 'State'

		INNER JOIN (SELECT  pol.ENTITY_REFERENCE ,		   
							l.mil_source_element_value AS state_code ,
							SUM(cov.MCO_TRANSACTION_PREMIUM) AS cov_total_amount
					FROM    ca.VW_MIS_QUOTE_POLICIES pol
							INNER JOIN ca.MIS_COVERAGES cov ON cov.MCO_POLICY_REFERENCE = pol.ENTITY_REFERENCE
							INNER JOIN ca.LOOKUP_COVERALL_AORTA_GL_COVERAGE_MAPPING ctyp ON cov.MCO_CTI_COVERAGE_CODE = ctyp.COVERALL_COVERAGE_CODE
							INNER JOIN ca.MIS_LOOKUPS l ON LEFT(l.MIL_TARGET_ELEMENT_VALUE,2) = cov.MCO_COVERAGE_STATE
																						  AND MIL_SOURCE = 'RI'
																						  AND l.MIL_SOURCE_ELEMENT_NAME = 'State'
					WHERE   1 = 1
						AND cov.MCO_TRANSACTION_PREMIUM <> 0
						AND ( MCO_CTI_COVERAGE_CODE NOT LIKE 'SURC-%'
							AND MCO_CTI_COVERAGE_CODE NOT LIKE 'TAX-%'
							AND MCO_CTI_COVERAGE_CODE NOT LIKE 'FEE-%'
							AND MCO_CTI_COVERAGE_CODE NOT IN ('COLLECT-KYLGPCT',
													'COLLECT-KYMT',
													'ATTORNEY-UM',
													'ATTORNEY-LIAB',
													'BAL-MIN')
							)
					GROUP BY pol.ENTITY_REFERENCE ,		
							l.mil_source_element_value ) state_totals ON state_totals.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
																	AND state_totals.state_code = l.mil_source_element_value

		INNER JOIN ( SELECT ENTITY_REFERENCE ,
                            State ,
                            COALESCE(Fee, 0) AS Fee ,
                            COALESCE(Tax, 0) AS Tax ,
                            COALESCE(Surcharge, 0) AS Surcharge
                     FROM   ( SELECT    ENTITY_REFERENCE ,
                                        state ,
                                        SUM(Amount) AS amount ,
                                        Type
                              FROM      ( SELECT    p.ENTITY_REFERENCE ,
                                                    l.mil_source_element_value State ,
                                                    c.MCO_TRANSACTION_PREMIUM Amount ,
                                                    CASE WHEN LEFT(MCO_CTI_COVERAGE_CODE,
                                                              3) = 'TAX'
                                                         THEN 'TAX'
                                                         WHEN LEFT(MCO_CTI_COVERAGE_CODE,
                                                              3) = 'FEE'
                                                         THEN 'FEE'
                                                         WHEN LEFT(MCO_CTI_COVERAGE_CODE,
                                                              4) = 'SURC'
                                                         THEN 'SURCHARGE'
                                                         WHEN MCO_CTI_COVERAGE_CODE IN (
                                                              'COLLECT-KYLGPCT',
                                                              'COLLECT-KYMT',
                                                              'ATTORNEY-UM',
                                                              'ATTORNEY-LIAB' )
                                                         THEN 'FEE'
                                                    END AS Type
                                          FROM      ca.VW_MIS_QUOTE_POLICIES p
                                                    INNER JOIN ca.MIS_COVERAGES c ON c.MCO_POLICY_REFERENCE = p.ENTITY_REFERENCE
                                                    INNER JOIN ca.MIS_LOOKUPS l ON LEFT(l.MIL_TARGET_ELEMENT_VALUE,
                                                              2) = c.MCO_COVERAGE_STATE
                                                              AND MIL_SOURCE = 'RI'
                                                              AND l.MIL_SOURCE_ELEMENT_NAME = 'State'
                                          WHERE     1 = 1
                                                    AND ( MCO_CTI_COVERAGE_CODE LIKE 'SURC-%'
                                                          OR MCO_CTI_COVERAGE_CODE LIKE 'TAX-%'
                                                          OR MCO_CTI_COVERAGE_CODE LIKE 'FEE-%'
                                                          OR MCO_CTI_COVERAGE_CODE IN (
                                                          'COLLECT-KYLGPCT',
                                                          'COLLECT-KYMT',
                                                          'ATTORNEY-UM',
                                                          'ATTORNEY-LIAB' )
                                                        )
                                        ) x
                              GROUP BY  x.ENTITY_REFERENCE ,
                                        x.state ,
                                        x.Type
                            ) src PIVOT ( SUM(amount) FOR Type IN ( [Fee],
                                                              [Surcharge],
                                                              [Tax] ) ) AS pvt
                   ) stf ON stf.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
                            AND stf.state = l.mil_source_element_value
WHERE   1 = 1
    AND cov.MCO_TRANSACTION_PREMIUM <> 0
	-- AND pol.ENTITY_REFERENCE = 'PICCP0000000610008'
	AND ( MCO_CTI_COVERAGE_CODE NOT LIKE 'SURC-%'
		AND MCO_CTI_COVERAGE_CODE NOT LIKE 'TAX-%'
		AND MCO_CTI_COVERAGE_CODE NOT LIKE 'FEE-%'
		AND MCO_CTI_COVERAGE_CODE NOT IN ('COLLECT-KYLGPCT',
								'COLLECT-KYMT',
								'ATTORNEY-UM',
								'ATTORNEY-LIAB',
								'BAL-MIN')
		)
GROUP BY pol.ENTITY_REFERENCE ,		
        cov.MCO_CTI_COVERAGE_CODE ,
		cov.MCO_COVERAGE_PART_REFERENCE ,
		cov.MCO_RISK_REFERENCE ,
		ctyp.AORTA_COVERAGE_CODE ,
		cov.MCO_COVERAGE_REFERENCE ,
		l.mil_source_element_value ,
		stf.Fee ,
		stf.Tax ,
		stf.Surcharge ,
		state_totals.cov_total_amount
		
