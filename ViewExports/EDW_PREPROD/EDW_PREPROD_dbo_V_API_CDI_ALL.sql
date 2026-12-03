
/********************************************/
/*       V10. CDI's                         */
/********************************************/
/*

Description:

Information on CDI's.

(should be extended).

*/

CREATE VIEW dbo.V_API_CDI_ALL AS
SELECT
	cdi.default_name 	cdi_name,
	dbo.uf_identifier_value_as_at(cdi.oid,
						'$SYS_LBL',
						CASE WHEN cdi.dt_before > convert(datetime,'9999-12-30',20) 
						  	THEN convert(datetime,'9999-12-30',20)
			          		ELSE cdi.dt_before
						END) cdi_system_label,
	CASE dbo.uf_property_of_class_as_at(cdi.oid,
							'$CDI_TYPE',
							CASE WHEN cdi.dt_before > convert(datetime,'9999-12-30',20) 
						  		THEN convert(datetime,'9999-12-30',20)
			          			ELSE cdi.dt_before
							END)
		WHEN '$DERIV_FML' THEN 'Derived By Formula'
		WHEN '$DERIV_CNV' THEN 'Derived By Conversion'
		WHEN '$DERIV_AGG' THEN 'Derived By Aggregation'
	END cdi_type_name,
	CASE dbo.uf_property_of_class_as_at(cdi.oid,
							'$SUMMABLE',
							CASE WHEN cdi.dt_before > convert(datetime,'9999-12-30',20) 
						  		THEN convert(datetime,'9999-12-30',20)
			          			ELSE cdi.dt_before
							END)
		WHEN '$NON_SUM'   THEN 'Non summable'
		WHEN '$SUM'       THEN 'Summable'
		WHEN '$NON_SUM_T' THEN 'Not Summable Against Time'
		WHEN '$SUM_DIM'   THEN 'Summable Against A Dimension'
	END cdi_sum_name,
	uom.default_name 	uom_name,
	cdi.oid			cdi_id,
	dbo.uf_property_of_class_as_at(cdi.oid,
						 '$CDI_TYPE',
						 CASE WHEN cdi.dt_before > convert(datetime,'9999-12-30',20) 
						  	 THEN convert(datetime,'9999-12-30',20)
			          		 ELSE cdi.dt_before
						 END)	cdi_type,
	dbo.uf_property_of_class_as_at(cdi.oid,
						 '$SUMMABLE',
						 CASE WHEN cdi.dt_before > convert(datetime,'9999-12-30',20) 
						  	  THEN convert(datetime,'9999-12-30',20)
			          		 ELSE cdi.dt_before
						 END)	cdi_sum,
	uom.oid 		uom_id,
	dbo.uf_descriptor_value_string_as_at(cdi.oid,
							 '$DEFN',
							 CASE WHEN cdi.dt_before > convert(datetime,'9999-12-30',20) 
						  		 THEN convert(datetime,'9999-12-30',20)
			          			 ELSE cdi.dt_before
							 END) cdi_definition,
	cdi.dt_on_or_after start_date,
	cdi.dt_before
FROM
	     wos_all_history AS cdi
	LEFT OUTER JOIN abos AS uom_assoc
	ON   uom_assoc.p_wo = cdi.oid
	AND  uom_assoc.ass_typ='$CDI_UOM'
	LEFT OUTER JOIN wos_all AS uom
	ON   uom.oid = uom_assoc.c_wo
WHERE
	    cdi.obj_typ ='$CDI'

