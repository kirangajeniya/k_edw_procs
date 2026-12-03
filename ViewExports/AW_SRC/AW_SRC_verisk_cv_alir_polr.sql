
CREATE VIEW [verisk].[cv_alir_polr]
AS

-- POLR
SELECT DISTINCT 1 AS record_order,
	pol.DATE_MODIFIED,
	'POLR' AS record_type,
	pol.ENTITY_REFERENCE AS entity_reference,
	0 AS vehicle_no,
	'' AS vin,	
	'POLR' -- AS record_type
  + (iss.INSURER_AM_BEST COLLATE DATABASE_DEFAULT) -- AS AM_Best_Number
  + CONVERT(CHAR(25),COALESCE(pol.DISPLAY_POLICY_NUMBER,'')) -- AS policy_num
  + CONVERT(CHAR(2), COALESCE('CA','')) -- AS line_of_biz_lob
  + CONVERT(CHAR(8),COALESCE(pol.TRANS_EFFECTIVE_DATE,''),112) -- AS txn_effective_date
  + (iss.INSURER_NAIC COLLATE DATABASE_DEFAULT) -- AS naic_code 
  + CONVERT(CHAR(20), COALESCE((iss.Insurer_Code COLLATE DATABASE_DEFAULT),'')) -- AS company_name
  + CONVERT(CHAR(1), COALESCE(' ','')) -- AS risk_class
  + CONVERT(CHAR(2), COALESCE('CC','')) -- AS policy_class
  + CONVERT(CHAR(8),COALESCE(pol.EFFECTIVE_DATE,''),112) -- AS policy_inception_date
  + CONVERT(CHAR(8),COALESCE(pol.EFFECTIVE_DATE,''),112) -- AS policy_term_begin_date
  + CONVERT(CHAR(8),COALESCE(pol.EXPIRATION_DATE,''),112) -- AS policy_term_end_date
  + CASE 
		WHEN TRANSACTION_CODE = '04' THEN CONVERT(CHAR(8),COALESCE(CANCEL_DATE,NOTICE_DATE,''),112)		
		WHEN TRANSACTION_CODE = '04A' THEN CONVERT(CHAR(8),COALESCE(CANCEL_DATE,NOTICE_DATE,''),112)
		ELSE CONVERT(CHAR(8), COALESCE(NULL,''))		
		END 
  + CONVERT(CHAR(1), COALESCE('U','')) -- AS mail_add_type
  + CONVERT(CHAR(50), COALESCE(adr.LINE_1,'')) -- AS mail_add_line_1
  + CONVERT(CHAR(50), COALESCE(adr.LINE_2,'')) -- AS mail_add_line_2
  + CONVERT(CHAR(30), COALESCE(adr.CITY,'')) -- AS mail_add_city
  + CONVERT(CHAR(2), COALESCE(adr.STATE_CODE,'')) -- AS mail_add_state
  + CONVERT(CHAR(9), COALESCE(adr.ZIP_CODE,'')) -- AS mail_add_postal_code
  + CONVERT(CHAR(2), COALESCE(NULL,'')) -- AS mail_add_country_code
  + CONVERT(CHAR(3), COALESCE(NULL,'')) -- AS home_phone_area_code
  + CONVERT(CHAR(7), COALESCE(NULL,'')) -- AS home_phone_num
  + CONVERT(CHAR(3), COALESCE(NULL,'')) -- AS cell_phone_area_code
  + CONVERT(CHAR(7), COALESCE(NULL,'')) -- AS cell_phone_num
  + CONVERT(CHAR(3), COALESCE(NULL,'')) -- AS biz_phone_area_code
  + CONVERT(CHAR(7), COALESCE(NULL,'')) -- AS biz_phone_num
  + CONVERT(CHAR(4), COALESCE(NULL,'')) -- AS biz_phone_extension
  + CASE 
		  WHEN pol.TRANSACTION_CODE = '03'  THEN 'ED'
          WHEN pol.TRANSACTION_CODE = '08'  THEN 'ED'
          WHEN pol.TRANSACTION_CODE = '19'  THEN 'RI'
          WHEN pol.TRANSACTION_CODE = '19A' THEN 'RI'
          WHEN pol.TRANSACTION_CODE = '01'  THEN 'XX'
          WHEN pol.TRANSACTION_CODE = '04'  AND adr.STATE_CODE != 'SC' THEN 'CA'
          WHEN pol.TRANSACTION_CODE = '04A' AND adr.STATE_CODE != 'SC' THEN 'CA'
          WHEN pol.TRANSACTION_CODE = '04'  AND adr.STATE_CODE = 'SC' AND pol.CANCEL_DESCRIPTION = 'Policy Rewritten' THEN 'CW'
		  WHEN pol.TRANSACTION_CODE = '04'  AND adr.STATE_CODE = 'SC' AND pol.CANCEL_DESCRIPTION = 'Coverage Placed Elsewhere' THEN 'NT'
		  WHEN pol.TRANSACTION_CODE = '04'  AND adr.STATE_CODE = 'SC' AND pol.CANCEL_DESCRIPTION = 'Insured Request' THEN 'IC'
		  WHEN pol.TRANSACTION_CODE = '04'  AND adr.STATE_CODE = 'SC' AND pol.CANCEL_DESCRIPTION = 'Non-Payment of Premium' THEN 'NP'
		  WHEN pol.TRANSACTION_CODE = '04'  AND adr.STATE_CODE = 'SC' AND pol.CANCEL_DESCRIPTION = 'Out of Business' THEN 'NR'
		  WHEN pol.TRANSACTION_CODE = '04'  AND adr.STATE_CODE = 'SC' AND pol.CANCEL_DESCRIPTION = 'Cancel Not Subject Audit' THEN 'NR'
          WHEN pol.TRANSACTION_CODE = '04A'  AND adr.STATE_CODE = 'SC' AND pol.CANCEL_DESCRIPTION = 'Policy Rewritten' THEN 'CW'
		  WHEN pol.TRANSACTION_CODE = '04A'  AND adr.STATE_CODE = 'SC' AND pol.CANCEL_DESCRIPTION = 'Coverage Placed Elsewhere' THEN 'NT'
		  WHEN pol.TRANSACTION_CODE = '04A'  AND adr.STATE_CODE = 'SC' AND pol.CANCEL_DESCRIPTION = 'Insured Request' THEN 'IC'
		  WHEN pol.TRANSACTION_CODE = '04A'  AND adr.STATE_CODE = 'SC' AND pol.CANCEL_DESCRIPTION = 'Non-Payment of Premium' THEN 'NP'
		  WHEN pol.TRANSACTION_CODE = '04A'  AND adr.STATE_CODE = 'SC' AND pol.CANCEL_DESCRIPTION = 'Out of Business' THEN 'NR'
		  WHEN pol.TRANSACTION_CODE = '04A'  AND adr.STATE_CODE = 'SC' AND pol.CANCEL_DESCRIPTION = 'Cancel Not Subject Audit' THEN 'NR'
		  WHEN EXISTS (SELECT TOP 1  *
						FROM AW_SRC.ca.RT_MIS_QUOTE_POLICIES 
						WHERE ENTITY_REFERENCE = pol.ENTITY_REFERENCE 
						AND AW_INSERT_DATETIME < pol.AW_INSERT_DATETIME) 
			THEN 'ED'
		  WHEN SUBSTRING(pol.ENTITY_REFERENCE,16,3) = '000' 
			AND SUBSTRING(pol.ENTITY_REFERENCE,15,1) = '0' 
			AND pol.TRANS_EFFECTIVE_DATE = pol.EFFECTIVE_DATE 
			AND pol.CANCEL_DATE IS NULL THEN 'NB'
		  WHEN SUBSTRING(pol.ENTITY_REFERENCE,16,3) = '000' AND SUBSTRING(pol.ENTITY_REFERENCE,15,1) != '0' THEN 'RW'
          ELSE 'ED'
      END -- AS txn_code
  + CONVERT(CHAR(9), COALESCE(NULL,'')) -- AS policy_prem
  + CONVERT(CHAR(1), COALESCE(NULL,'')) -- AS prem_payment_plan
  + CONVERT(CHAR(2), COALESCE(NULL,'')) -- AS prem_method_of_payment
  + CONVERT(CHAR(8), COALESCE(NULL,'')) -- AS txn_processing_date
  + CONVERT(CHAR(30), COALESCE(NULL,'')) -- AS prdcrs_num
  + CONVERT(CHAR(20), COALESCE(NULL,'')) -- AS prdcrs_fein
  + CONVERT(CHAR(50), COALESCE(NULL,'')) -- AS prdcrs_name
  + CONVERT(CHAR(1), COALESCE(NULL,'')) -- AS prdcrs_add_type
  + CONVERT(CHAR(50), COALESCE(NULL,'')) -- AS prdcrs_add_line_1
  + CONVERT(CHAR(50), COALESCE(NULL,'')) -- AS prdcrs_add_line_2
  + CONVERT(CHAR(30), COALESCE(NULL,'')) -- AS prdcrs_add_city
  + CONVERT(CHAR(2), COALESCE(NULL,'')) -- AS prdcrs_add_state
  + CONVERT(CHAR(9), COALESCE(NULL,'')) -- AS prdcrs_add_postal_code
  + CONVERT(CHAR(2), COALESCE(NULL,'')) -- AS prdcrs_add_country_code
  + CONVERT(CHAR(3), COALESCE(NULL,'')) -- AS prdcrs_phone_area_code
  + CONVERT(CHAR(7), COALESCE(NULL,'')) -- AS prdcrs_phone_num
  + CONVERT(CHAR(50), COALESCE(NULL,'')) -- AS prdcrs_email_add
  + CONVERT(CHAR(15), COALESCE(NULL,'')) -- AS clients_unique_txn_id
  + CONVERT(CHAR(25), COALESCE(NULL,'')) -- AS cust_alternate_policy_num
  + CONVERT(CHAR(11), COALESCE(NULL,'')) -- AS cust_group_id
  + CONVERT(CHAR(8), COALESCE(NULL,'')) -- AS cve_internal_use
  + CONVERT(CHAR(469), COALESCE(NULL,'')) -- AS filler 
  AS rec
FROM AW_SRC.ca.RT_MIS_QUOTE_POLICIES pol
	INNER JOIN AW_SRC.ca.RT_MIS_INSUREDS ins
		ON pol.ENTITY_REFERENCE = ins.ENTITY_REFERENCE
		AND ins.FK_COLUMN_NAME = 'POLICY_INSURED'
	INNER JOIN AW_SRC.ca.RT_MIS_ADDRESSES adr
		ON pol.ENTITY_REFERENCE = adr.ENTITY_REFERENCE
		AND adr.FK_COLUMN_NAME = 'INSURED_ADDRESS'	
	INNER JOIN AW_SRC.ca.RT_MIS_PRODUCERS prd
		ON pol.ENTITY_REFERENCE = prd.ENTITY_REFERENCE
		AND prd.FK_COLUMN_NAME = 'POLICY_PRODUCER'
	INNER JOIN AW_SRC.ca.RT_MIS_VEHICLES veh
		ON pol.ENTITY_REFERENCE = veh.ENTITY_REFERENCE
	INNER JOIN AW_SRC.ca.RT_MIS_CA_ALL_COVERAGES cov
		ON cov.ENTITY_REFERENCE = veh.ENTITY_REFERENCE
		AND cov.VEHICLE_NO = veh.VEHICLE_NO
	INNER JOIN EDW_PREPROD.dbo.LOOKUP_STAT_INSURER_FEIN_NAIC_ISO_ISS iss
		ON iss.INSURER_SHORT_CODE = pol.COMPANY_CODE COLLATE DATABASE_DEFAULT
WHERE LEN(veh.VIN) = 17
AND veh.RISK_STATE IS NOT NULL
AND veh.VIN_VALIDATED = 'Y'
AND NOT (veh.VEHICLE_TYPE = 'Trucks, Tractors and Trailers'
	AND veh.VEHICLE_SIZE = 'Trailers')
AND pol.AW_IS_CURRENT = 1
AND ins.AW_IS_CURRENT = 1
AND adr.AW_IS_CURRENT = 1
AND prd.AW_IS_CURRENT = 1
AND veh.AW_IS_CURRENT = 1
AND cov.AW_IS_CURRENT = 1
