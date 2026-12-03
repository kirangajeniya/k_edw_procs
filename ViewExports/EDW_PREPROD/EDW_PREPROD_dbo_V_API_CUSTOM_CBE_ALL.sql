
CREATE VIEW dbo.V_API_CUSTOM_CBE_ALL
AS
SELECT
	cbe.default_name 		cbe_name,
	cbe.oid			cbe_id,	
	dbo.uf_identifier_value_as_at(cbe.oid,
				     	  '$SYS_LBL',
					  CASE WHEN cbe.dt_before > convert(datetime,'9999-12-30',20)
						   THEN convert(datetime,'9999-12-30',20)
			          	  ELSE cbe.dt_before
					  END ) cbe_system_label,
	dbo.uf_getparent_as_at('$CLSN_CBE',
				      cbe.oid,
					CASE WHEN cbe.dt_before > convert(datetime,'9999-12-30',20) 
						THEN convert(datetime,'9999-12-30',20)
			          	ELSE cbe.dt_before
					END) supertype_id,
	dbo.uf_getparent_as_at('$CMP_CSD',
					cbe.oid,
					CASE WHEN cbe.dt_before > convert(datetime,'9999-12-30',20) 
						THEN convert(datetime,'9999-12-30',20)
			          	ELSE cbe.dt_before
					END) csd_id,
	cbe_type.pty		cbe_type,
	dbo.uf_PROPERTY_OF_CLASS_AS_AT(cbe.oid,
				     	    '$CARDNLTY',
					    CASE WHEN cbe.dt_before > convert(datetime,'9999-12-30',20)
						    THEN convert(datetime,'9999-12-30',20)
			          	    ELSE cbe.dt_before
					    END) cbe_cardinality,
	dbo.uf_PROPERTY_OF_CLASS_AS_AT(cbe.oid,
						'$DIM_TYP',
						CASE WHEN cbe.dt_before > convert(datetime,'9999-12-30',20) 
							THEN convert(datetime,'9999-12-30',20)
			          		ELSE cbe.dt_before
						END) dim_set,
	dbo.uf_descriptor_value_string_as_at(cbe.oid,
					  		'$DEFN',
					  		CASE WHEN cbe.dt_before > convert(datetime,'9999-12-30',20) 
						  		THEN convert(datetime,'9999-12-30',20)
			          	  		ELSE cbe.dt_before
					  		END) cbe_definition,
	dbo.UF_GETPARENTNAME_AS_AT('$CMP_DIM',
					   cbe.oid,
					   CASE WHEN cbe.dt_before > convert(datetime,'9999-12-30',20) 
						   THEN convert(datetime,'9999-12-30',20)
			          	   ELSE convert(datetime,'9999-12-30',20)
					   END) dimension_name,
	dbo.uf_getparent_as_at('$CMP_DIM',
					cbe.oid,
					CASE WHEN cbe.dt_before > convert(datetime,'9999-12-30',20) 
						  THEN convert(datetime,'9999-12-30',20)
			          	ELSE cbe.dt_before
					END) dimension_oid,
  	cls_cust.thing2 custom_table_id,
	a.text_value custom_table_name,
	cbe.dt_on_or_after start_date,
	cbe.dt_before end_date
FROM
	wos_all_history AS cbe 
	JOIN property_details cbe_type
	ON   cbe_type.obj = cbe.OID
	AND  cbe_type.cls = '$CBE_TYPE'
	AND  cbe_type.pty = '$CUST_CBE'
  	JOIN thingt cls_cust
  	ON   cls_cust.thing3 = cbe.oid
  	AND  cls_cust.thing1 = '$CLS_CUST'
	JOIN attributet a
	ON   a.subject = cls_cust.thing2
	AND  a.class_id = '$SYS_LBL'
WHERE cbe.obj_typ = '$CBE'

