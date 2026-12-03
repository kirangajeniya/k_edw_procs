
CREATE VIEW [verisk].[cv_alir_prp1]
AS
-- PRP1
SELECT 3 AS record_order,
	pol.DATE_MODIFIED,
	'PRP1' AS record_type,
	pol.ENTITY_REFERENCE AS entity_reference,
	veh.VEHICLE_NO AS vehicle_no,
	veh.VIN AS vin,
	'PRP1' -- AS record_type
  + (iss.INSURER_AM_BEST COLLATE DATABASE_DEFAULT) -- AS AM_Best_Number
  + CONVERT(CHAR(25), COALESCE(pol.DISPLAY_POLICY_NUMBER, '')) -- AS policy_num
  + CONVERT(CHAR(2), COALESCE('CA','')) -- AS line_of_biz_lob
  + CONVERT(CHAR(8), COALESCE(pol.TRANS_EFFECTIVE_DATE, ''),112) --AS txn_effective_date 
  + CONVERT(CHAR(25), COALESCE(veh.VIN,'')) -- AS vin
  + CONVERT(CHAR(2), COALESCE(veh.RISK_STATE, adr.STATE_CODE)) -- as Regisatration state
  + CONVERT(CHAR(1), COALESCE(NULL,'')) -- AS leased_veh
  + CONVERT(CHAR(8), COALESCE(NULL,'')) -- AS certificate_date
  + CONVERT(CHAR(25), COALESCE(NULL,'')) -- AS prior_policy_if_changed
  + CONVERT(CHAR(1), COALESCE('U','')) -- AS reg_add_type
  + CONVERT(CHAR(50), COALESCE(adr.LINE_1,'')) -- AS mail_add_line_1
  + CONVERT(CHAR(50), COALESCE(adr.LINE_2,'')) -- AS mail_add_line_2
  + CONVERT(CHAR(30), COALESCE(adr.CITY,'')) -- AS mail_add_city
  + CONVERT(CHAR(2), COALESCE(adr.STATE_CODE,'')) -- AS mail_add_state
  + CONVERT(CHAR(9), COALESCE(adr.ZIP_CODE,'')) -- AS mail_add_postal_code
  + CONVERT(CHAR(2), COALESCE(NULL,'')) -- AS reg_add_country_code
  + CONVERT(CHAR(4), COALESCE(NULL,'')) -- AS fleet_count
  + CONVERT(CHAR(1), COALESCE('N','')) -- AS out_of_state_insurance
  + CONVERT(CHAR(1), COALESCE('N','')) -- AS gray_flag
  + CONVERT(CHAR(6), COALESCE(NULL,'')) -- AS filler
  + CONVERT(CHAR(3), COALESCE('000','')) -- AS veh_garage_town
  + CONVERT(CHAR(3), COALESCE('000','')) -- AS premium_town
  + CONVERT(CHAR(3), COALESCE('PAN','')) -- AS veh_license_plate_type
  + CONVERT(CHAR(1), COALESCE('X','')) -- AS veh_license_plate_color
  + CONVERT(CHAR(5), COALESCE('00000','')) -- AS unpaid_premium
  + CONVERT(CHAR(16), COALESCE('0000000000000000','')) -- AS binder_num
  + CONVERT(CHAR(1), COALESCE(NULL,'')) -- AS ip_1_type
  + CONVERT(CHAR(50), COALESCE(NULL,'')) -- AS ip_1_name
  + CONVERT(CHAR(1), COALESCE(NULL,'')) -- AS ip_1_add_type  
  + CONVERT(CHAR(50), COALESCE(NULL,'')) -- AS ip_1_add_line_1
  + CONVERT(CHAR(50), COALESCE(NULL,'')) -- AS ip_1_add_line_2
  + CONVERT(CHAR(30), COALESCE(NULL,'')) -- AS ip_1_add_city
  + CONVERT(CHAR(2), COALESCE(NULL,'')) -- AS ip_1_add_state
  + CONVERT(CHAR(9), COALESCE(NULL,'')) -- AS ip_1_add_postal_code
  + CONVERT(CHAR(2), COALESCE(NULL,'')) -- AS ip_1_add_country_code
  + CONVERT(CHAR(9), COALESCE(NULL,'')) -- AS ip_1_aba_num
  + CONVERT(CHAR(40), COALESCE(NULL,'')) -- AS ip_1_loan_num
  + CONVERT(CHAR(1), COALESCE(NULL,'')) -- AS ip_2_type
  + CONVERT(CHAR(50), COALESCE(NULL,'')) -- AS ip_2_name
  + CONVERT(CHAR(1), COALESCE(NULL,'')) -- AS ip_2_add_type
  + CONVERT(CHAR(50), COALESCE(NULL,'')) -- AS ip_2_add_line_1
  + CONVERT(CHAR(50), COALESCE(NULL,'')) -- AS ip_2_add_line_2
  + CONVERT(CHAR(30), COALESCE(NULL,'')) -- AS ip_2_add_city
  + CONVERT(CHAR(2), COALESCE(NULL,'')) -- AS ip_2_add_state
  + CONVERT(CHAR(9), COALESCE(NULL,'')) -- AS ip_2_add_postal_code
  + CONVERT(CHAR(2), COALESCE(NULL,'')) -- AS ip_2_add_country_code
  + CONVERT(CHAR(9), COALESCE(NULL,'')) -- AS ip_2_aba_num
  + CONVERT(CHAR(40), COALESCE(NULL,'')) -- AS ip_2_loan_num
  + CONVERT(CHAR(1), COALESCE(NULL,'')) -- AS ip_3_type
  + CONVERT(CHAR(50), COALESCE(NULL,'')) -- AS ip_3_name
  + CONVERT(CHAR(1), COALESCE(NULL,'')) -- AS ip_3_add_type
  + CONVERT(CHAR(50), COALESCE(NULL,'')) -- AS ip_3_add_line_1
  + CONVERT(CHAR(50), COALESCE(NULL,'')) -- AS ip_3_add_line_2
  + CONVERT(CHAR(30), COALESCE(NULL,'')) -- AS ip_3_add_city
  + CONVERT(CHAR(2), COALESCE(NULL,'')) -- AS ip_3_add_state
  + CONVERT(CHAR(9), COALESCE(NULL,'')) -- AS ip_3_add_postal_code
  + CONVERT(CHAR(2), COALESCE(NULL,'')) -- AS ip_3_add_country_code
  + CONVERT(CHAR(9), COALESCE(NULL,'')) -- AS ip_3_aba_num
  + CONVERT(CHAR(40), COALESCE(NULL,'')) -- AS ip_3_loan_num
  + CONVERT(CHAR(1), COALESCE('B','')) -- AS veh_regstrnt_entity_type
  + CONVERT(CHAR(25), COALESCE(NULL,'')) -- AS veh_regstrnt_drv_lic_num
  + CONVERT(CHAR(2), COALESCE(NULL,'')) -- AS veh_regstrnt_drv_lic_state
  + CONVERT(CHAR(9), COALESCE('000000000','')) -- AS veh_regstrnt_ssn
  + CONVERT(CHAR(20), COALESCE(NULL,'')) -- AS veh_regstrnt_federal_id
  + CONVERT(CHAR(20), CASE
      WHEN UPPER(loc.NAME) LIKE '%#REG' THEN veh.VIN
      ELSE COALESCE(veh.RISK_STATE,'')
    END)  -- AS veh_regstrnt_state_id
  + CONVERT(CHAR(15), COALESCE(NULL,'')) -- AS veh_license_plate_num
  + CONVERT(CHAR(7), COALESCE(NULL,'')) -- AS veh_reg_num
  + CONVERT(CHAR(2), COALESCE(NULL,'')) -- AS veh_premium_state
  + CONVERT(CHAR(5), COALESCE(NULL,'')) -- AS veh_naic_state
  + CONVERT(CHAR(6), COALESCE(NULL,'')) -- AS filler
  AS rec
FROM AW_SRC.ca.RT_MIS_QUOTE_POLICIES pol
	INNER JOIN AW_SRC.ca.RT_MIS_VEHICLES veh
		ON pol.ENTITY_REFERENCE = veh.ENTITY_REFERENCE
	INNER JOIN AW_SRC.ca.RT_mis_ca_all_coverages cov
		ON cov.ENTITY_REFERENCE = veh.ENTITY_REFERENCE
		AND cov.VEHICLE_NO = veh.VEHICLE_NO
	INNER JOIN AW_SRC.ca.RT_MIS_ADDRESSES adr
		ON pol.ENTITY_REFERENCE = adr.ENTITY_REFERENCE
		AND adr.FK_COLUMN_NAME = 'VEHICLE_ADDRESS'
		AND adr.FK_COLUMN_VALUE = veh.GID
	LEFT JOIN AW_SRC.ca.RT_MIS_LOCATIONS loc 
		ON veh.ENTITY_REFERENCE = loc.ENTITY_REFERENCE
		AND veh.FK_COLUMN_VALUE = loc.FK_COLUMN_VALUE
		AND loc.FK_COLUMN_NAME = 'LOB_CA_LOCATIONS'
		AND veh.FK_COLUMN_NAME = 'LOB_CA_VEHICLES'
		AND veh.C_LOCATION_ID = loc.GID
	INNER JOIN EDW_PREPROD.dbo.LOOKUP_STAT_INSURER_FEIN_NAIC_ISO_ISS iss
		ON iss.INSURER_SHORT_CODE = pol.COMPANY_CODE COLLATE DATABASE_DEFAULT
WHERE LEN(veh.VIN) = 17
AND veh.RISK_STATE IS NOT NULL
AND veh.VIN_VALIDATED = 'Y'
AND NOT (veh.VEHICLE_TYPE = 'Trucks, Tractors and Trailers'
	AND veh.VEHICLE_SIZE = 'Trailers')
AND pol.AW_IS_CURRENT = 1
AND adr.AW_IS_CURRENT = 1
AND loc.AW_IS_CURRENT = 1
AND veh.AW_IS_CURRENT = 1
AND cov.AW_IS_CURRENT = 1

