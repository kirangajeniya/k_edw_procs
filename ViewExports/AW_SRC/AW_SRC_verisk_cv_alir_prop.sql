
CREATE VIEW [verisk].[cv_alir_prop]
AS
-- PROP
SELECT 2 AS record_order,
	pol.DATE_MODIFIED,
	'PROP' AS record_type,
	pol.ENTITY_REFERENCE AS entity_reference,
	veh.VEHICLE_NO AS vehicle_no, 
	veh.VIN AS vin, 
  'PROP' --AS record_type
  + (iss.INSURER_AM_BEST COLLATE DATABASE_DEFAULT) -- AS AM_Best_Number
  + CONVERT(CHAR(25), COALESCE(pol.DISPLAY_POLICY_NUMBER,'')) -- AS policy_num
  + CONVERT(CHAR(2), COALESCE('CA','')) --AS line_of_biz_lob
  + CONVERT(CHAR(8), COALESCE(pol.TRANS_EFFECTIVE_DATE,''),112) --AS txn_effective_date 
  + CONVERT(CHAR(2), COALESCE(NULL,'')) --AS sequence_num
  + CONVERT(CHAR(25), COALESCE(veh.VIN,'')) --AS vin
  + CONVERT(CHAR(10), COALESCE(veh.MAKE,''))--AS make
  + CONVERT(CHAR(25), COALESCE(veh.MODEL,'')) --AS model
  + CONVERT(CHAR(4), CONVERT(CHAR(4),CONVERT(INTEGER, veh.YEAR))) --AS model_year
  + CONVERT(CHAR(1), COALESCE('U','')) --AS property_add_type 
  + CONVERT(CHAR(50), COALESCE(NULL,'')) --AS mail_add_line_1
  + CONVERT(CHAR(50), COALESCE(NULL,'')) --AS mail_add_line_2
  + CONVERT(CHAR(30), COALESCE(NULL,'')) --AS mail_add_city
  + CONVERT(CHAR(2), COALESCE(NULL,'')) --AS mail_add_state
  + CONVERT(CHAR(9), COALESCE(NULL,'')) --AS mail_add_postal_code
  + CONVERT(CHAR(2), COALESCE(NULL,'')) --AS property_add_country_code
  + CONVERT(CHAR(1), COALESCE(NULL,'')) --AS business_use
  + CONVERT(CHAR(50), COALESCE(NULL,'')) --AS lien_hldr_name
  + CONVERT(CHAR(1), COALESCE(NULL,'')) --AS lien_hldr_add_type  
  + CONVERT(CHAR(50), COALESCE(NULL,'')) --AS lien_hldr_add_line_1
  + CONVERT(CHAR(50), COALESCE(NULL,'')) --AS lien_hldr_add_line_2
  + CONVERT(CHAR(30), COALESCE(NULL,'')) --AS lien_hldr_add_city
  + CONVERT(CHAR(2), COALESCE(NULL,'')) --AS lien_hldr_add_state
  + CONVERT(CHAR(9), COALESCE(NULL,'')) --AS lien_hldr_add_postal_code
  + CONVERT(CHAR(2), COALESCE(NULL,'')) --AS lien_hldr_add_country_code
  + CONVERT(CHAR(9), COALESCE(NULL,'')) --AS lien_hldr_aba_num
  + CONVERT(CHAR(40), COALESCE(NULL,'')) --AS lien_hldr_loan_num
  + CONVERT(CHAR(2), COALESCE(NULL,'')) --AS anti_theft_device
  + CONVERT(CHAR(6), COALESCE(NULL,'')) --AS iso_class_code_auto_only
  + CONVERT(CHAR(6), COALESCE(NULL,'')) --AS iso_main_policy_form_num
  + CONVERT(CHAR(1), COALESCE(NULL,'')) --AS construction_code
  + CONVERT(CHAR(4), COALESCE(NULL,'')) --AS year_built
  + CONVERT(CHAR(2), COALESCE(NULL,'')) --AS public_protection_class
  + CONVERT(CHAR(2), COALESCE(NULL,'')) --AS building_code_eff_grade
  + CONVERT(CHAR(3), COALESCE(NULL,'')) --AS territory_code
  + CONVERT(CHAR(8), COALESCE(NULL,'')) --AS square_footage  
  + limits.[COLL_DEDUCTIBLE]
  + limits.[OTC_DEDUCTIBLE]
  + limits.limits
  + CONVERT(CHAR(1), COALESCE(NULL,'')) --AS filler
  + CONVERT(CHAR(7), COALESCE(NULL,'')) --AS wind_deductible
  + CONVERT(CHAR(7), COALESCE(NULL,'')) --AS hail_deductible
  + CONVERT(CHAR(7), COALESCE(NULL,'')) --AS earthquake_deductible
  + CONVERT(CHAR(7), COALESCE(NULL,'')) --AS flood_deductible
  + CONVERT(CHAR(7), COALESCE(NULL,'')) --AS subsidence_deductible
  + CONVERT(CHAR(25), COALESCE(NULL,'')) --AS replaced_vehicle_vin
  + CONVERT(CHAR(8), COALESCE(NULL,'')) --AS vehicle_inception_date
  + CONVERT(CHAR(105), COALESCE(NULL,'')) --AS filler
  AS rec
FROM AW_SRC.ca.RT_MIS_QUOTE_POLICIES pol
	INNER JOIN AW_SRC.ca.RT_MIS_VEHICLES veh
		ON pol.ENTITY_REFERENCE = veh.ENTITY_REFERENCE
	INNER JOIN AW_SRC.verisk.cv_alir_formatted_coverage_limits limits
		ON pol.ENTITY_REFERENCE = limits.ENTITY_REFERENCE
		AND veh.VEHICLE_NO = limits.VEHICLE_NO		
	INNER JOIN EDW_PREPROD.dbo.LOOKUP_STAT_INSURER_FEIN_NAIC_ISO_ISS iss
		ON iss.INSURER_SHORT_CODE = pol.COMPANY_CODE COLLATE DATABASE_DEFAULT
WHERE LEN(veh.VIN) = 17
AND veh.RISK_STATE IS NOT NULL
AND veh.VIN_VALIDATED = 'Y'
AND NOT (veh.VEHICLE_TYPE = 'Trucks, Tractors and Trailers'
	AND veh.VEHICLE_SIZE = 'Trailers')
AND pol.AW_IS_CURRENT = 1
AND veh.AW_IS_CURRENT = 1



