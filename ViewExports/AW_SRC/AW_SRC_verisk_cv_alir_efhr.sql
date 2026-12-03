
CREATE VIEW [verisk].[cv_alir_efhr]
AS
SELECT 0 AS record_order, 	
	NULL AS coverall_modified_date,
	'EFHR' AS record_type,
	'' AS entity_reference,
	0 AS vehicle_no,
	'' AS vin,
	'EFHR'
	+ 'CF01'
	+ 'F'
	+ 'F'
	+ '   '
	+ CONVERT(NVARCHAR(8), GETDATE(), 112)
	+ REPLACE(CONVERT(NVARCHAR(8), GETDATE(), 108), ':', '')
	+ 'VERI'
	+ 'AAAAAAAA' --CONVERT(NVARCHAR(8), GETDATE() - 1, 112)
	+ 'BBBBBBBB' --CONVERT(NVARCHAR(8), GETDATE() - 1, 112)
	+ REPLICATE(' ', 1089 - LEN('')) AS rec


