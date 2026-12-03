

CREATE VIEW dbo.V_API_CDI AS
SELECT
	cdi.default_name 	cdi_name,
	dbo.uf_identifier_value(cdi.oid,'$SYS_LBL') cdi_system_label,
	CASE dbo.uf_property_of_class(cdi.oid,'$CDI_TYPE')
		WHEN '$DERIV_FML' THEN 'Derived By Formula'
		WHEN '$DERIV_CNV' THEN 'Derived By Conversion'
		WHEN '$DERIV_AGG' THEN 'Derived By Aggregation'
	END cdi_type_name,
	CASE dbo.uf_property_of_class(cdi.oid,'$SUMMABLE')
		WHEN '$NON_SUM'   THEN 'Non summable'
		WHEN '$SUM'       THEN 'Summable'
		WHEN '$NON_SUM_T' THEN 'Not Summable Against Time'
		WHEN '$SUM_DIM'   THEN 'Summable Against A Dimension'
	END cdi_sum_name,
	uom.default_name 	uom_name,
	cdi.oid			cdi_id,
	dbo.uf_property_of_class(cdi.oid,'$CDI_TYPE')	cdi_type,
	dbo.uf_property_of_class(cdi.oid,'$SUMMABLE')	cdi_sum,
	uom.oid 		uom_id,
	dbo.uf_descriptor_value_string(cdi.oid,'$DEFN') cdi_definition,
	cdi.dt_on_or_after start_date,
	cdi.dt_before
FROM
	     wos_all AS cdi
	LEFT OUTER JOIN abos AS uom_assoc
	ON   uom_assoc.p_wo = cdi.oid
	AND  uom_assoc.ass_typ='$CDI_UOM'
	AND  uom_assoc.dt_on_or_after <= getdate()
	AND  uom_assoc.dt_before > getdate()	
	LEFT OUTER JOIN wos_all AS uom
	ON   uom.oid = uom_assoc.c_wo
WHERE
	    cdi.obj_typ ='$CDI'

