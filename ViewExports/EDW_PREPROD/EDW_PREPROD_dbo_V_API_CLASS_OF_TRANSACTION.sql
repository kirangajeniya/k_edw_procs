

CREATE VIEW dbo.V_API_CLASS_OF_TRANSACTION AS
SELECT 
	cot.default_name 	cot_name,
	cot.oid		cot_id,
	dbo.uf_descriptor_value_string(cot.oid,'$DEFN') cot_definition,
	cot.dt_on_or_after start_date,
	cot.dt_before end_date
FROM 
	wos_all AS cot
WHERE
	cot.obj_typ ='$CLS_TRN'
AND   cot.dt_on_or_after <= getdate()
AND   cot.dt_before > getdate()

