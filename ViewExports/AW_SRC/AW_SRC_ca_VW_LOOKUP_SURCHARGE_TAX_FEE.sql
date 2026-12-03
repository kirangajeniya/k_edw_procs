
CREATE VIEW [ca].[VW_LOOKUP_SURCHARGE_TAX_FEE]
AS

SELECT ENTITY_REFERENCE
	, MCO_COVERAGE_PART_REFERENCE
	, MCO_RISK_REFERENCE
	, MCO_COVERAGE_REFERENCE
	, COALESCE(VEHICLE_NO, 0) AS VEHICLE_NO
	, coverage_code
	, state_amount
	, cov_amount
	, state_code
	, Surcharge
	, Tax
	, Fee
	, SUM(sur_pct) AS sur_pct
	, SUM(tax_pct) AS tax_pct
	, SUM(fee_pct) AS fee_pct
FROM (
SELECT	pol.ENTITY_REFERENCE ,
		veh.VEHICLE_NO ,
		cov.MCO_CTI_COVERAGE_CODE AS coverage_code ,
		MCO_COVERAGE_PART_REFERENCE ,
		MCO_RISK_REFERENCE ,
		MCO_COVERAGE_REFERENCE ,
		state_totals.SUM_TRANSACTION_PREMIUM AS state_amount ,
		cov.MCO_TRANSACTION_PREMIUM AS cov_amount ,
		lkp.MIL_SOURCE_ELEMENT_VALUE AS state_code ,
		stf.Surcharge ,
		stf.Tax ,
		stf.Fee ,
		(cov.MCO_TRANSACTION_PREMIUM / state_totals.SUM_TRANSACTION_PREMIUM) * stf.Surcharge AS sur_pct,
		(cov.MCO_TRANSACTION_PREMIUM / state_totals.SUM_TRANSACTION_PREMIUM) * stf.Tax AS tax_pct,
		(cov.MCO_TRANSACTION_PREMIUM / state_totals.SUM_TRANSACTION_PREMIUM) * stf.Fee AS fee_pct
		FROM ca.VW_MIS_QUOTE_POLICIES pol
		INNER JOIN ca.MIS_COVERAGES cov ON cov.MCO_POLICY_REFERENCE = pol.ENTITY_REFERENCE
		INNER JOIN ca.MIS_LOOKUPS lkp ON cov.MCO_COVERAGE_STATE = lkp.MIL_TARGET_ELEMENT_VALUE
			AND lkp.MIL_SOURCE_ELEMENT_NAME = 'State'
			AND lkp.MIL_TARGET_ELEMENT_NAME = 'StateCode'
			AND lkp.MIL_SOURCE = 'RI' 
		INNER JOIN ca.LOOKUP_AORTA_COVERAGE_TYPES ctyp ON cov.MCO_CTI_COVERAGE_CODE = ctyp.coverallCoverageCode
		INNER JOIN ca.MIS_RISKS rsk ON MCO_RISK_REFERENCE = MRI_RISK_REFERENCE
			AND MCO_POLICY_REFERENCE = MRI_POLICY_REFERENCE
		LEFT JOIN ca.RT_MIS_VEHICLES veh ON cov.MCO_POLICY_REFERENCE = veh.ENTITY_REFERENCE
			AND MRI_RISK_UNIT_NUMBER = veh.VEHICLE_NO
		LEFT JOIN ca.RT_MIS_INSUREDS insureds ON insureds.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
		LEFT JOIN ca.RT_MIS_ADDRESSES insured_addresses ON insured_addresses.FK_COLUMN_VALUE = insureds.GID
			AND insured_addresses.FK_COLUMN_NAME = 'INSURED_ADDRESS'
			AND insured_addresses.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
		INNER JOIN (SELECT ENTITY_REFERENCE
						, RISK_STATE
						, SUM(TRANSACTION_PREMIUM) AS SUM_TRANSACTION_PREMIUM
					FROM ca.RT_MIS_CA_ALL_COVERAGES
					WHERE 1 = 1
					GROUP BY ENTITY_REFERENCE
						, RISK_STATE) state_totals ON state_totals.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
													AND state_totals.RISK_STATE = lkp.MIL_SOURCE_ELEMENT_VALUE
													AND state_totals.SUM_TRANSACTION_PREMIUM <> 0
		INNER JOIN (SELECT ENTITY_REFERENCE
						, State
						, COALESCE(Fee,0) AS Fee
						, COALESCE(Tax,0) AS Tax
						, COALESCE(Surcharge,0) AS Surcharge
					FROM (
					SELECT  entity_reference
						, state
						, SUM(amount) AS amount
						, type
					FROM (SELECT p.entity_reference,
						l.mil_source_element_value State,
						 c.mco_transaction_premium Amount,
						 CASE
							WHEN LEFT(mco_cti_coverage_code,3) = 'TAX' THEN 'TAX'
							WHEN LEFT(mco_cti_coverage_code,3) = 'FEE' THEN 'FEE'
							WHEN LEFT(mco_cti_coverage_code,4) = 'SURC' THEN 'SURCHARGE'
							WHEN mco_cti_coverage_code IN ('COLLECT-KYLGPCT','COLLECT-KYMT','ATTORNEY-UM','ATTORNEY-LIAB') THEN 'FEE'
						 END AS Type
					FROM ca.vw_mis_quote_policies p
						INNER JOIN ca.mis_coverages c ON c.mco_policy_reference = p.entity_reference
						INNER JOIN ca.MIS_LOOKUPS l ON LEFT(l.MIL_TARGET_ELEMENT_VALUE,2) = c.mco_coverage_state AND MIL_SOURCE = 'RI' AND l.MIL_SOURCE_ELEMENT_NAME = 'State'
					WHERE 1 = 1
						AND (mco_cti_coverage_code LIKE 'SURC-%'
							OR mco_cti_coverage_code LIKE 'TAX-%'
							OR mco_cti_coverage_code LIKE 'FEE-%'
							OR mco_cti_coverage_code IN ('COLLECT-KYLGPCT','COLLECT-KYMT','ATTORNEY-UM','ATTORNEY-LIAB'))
						) x
					GROUP BY x.entity_reference
						, x.state
						, x.type
						) src
					PIVOT (SUM(amount) FOR type IN ([FEE],[SURCHARGE],[TAX])
					) AS pvt) stf ON stf.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
								AND stf.state = lkp.MIL_SOURCE_ELEMENT_VALUE
          WHERE     1 = 1
					AND cov.MCO_TRANSACTION_PREMIUM <> 0
		) AS z
		GROUP BY ENTITY_REFERENCE
		  , MCO_COVERAGE_PART_REFERENCE
		  , MCO_RISK_REFERENCE
		  , MCO_COVERAGE_REFERENCE
			, VEHICLE_NO
			, coverage_code
			, state_amount
			, cov_amount
			, state_code
			, Surcharge
			, Tax
			, Fee






