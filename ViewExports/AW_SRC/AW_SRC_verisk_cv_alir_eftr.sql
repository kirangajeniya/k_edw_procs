
CREATE VIEW [verisk].[cv_alir_eftr]
AS
SELECT 5 AS record_order, 	
	NULL AS coverall_modified_date,
	'EFTR' AS record_type,
	'' AS entity_reference,
	0 AS vehicle_no,
	'' AS vin,
	'EFTR'
	+ REPLICATE('0', 9 - LEN('')) 
	+ REPLICATE(' ', 1123 - LEN(''))
	+ '' AS rec

