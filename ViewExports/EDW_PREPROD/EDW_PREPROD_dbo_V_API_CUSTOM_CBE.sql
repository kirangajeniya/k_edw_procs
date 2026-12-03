
CREATE VIEW dbo.V_API_CUSTOM_CBE
AS
SELECT
	cbe.default_name 	cbe_name,
	cbe.oid			cbe_id,	
	dbo.uf_identifier_value(cbe.oid,'$SYS_LBL') cbe_system_label,
	dbo.uf_getparent('$CLSN_CBE',cbe.oid) supertype_id,
	dbo.uf_getparent('$CMP_CSD',cbe.oid) csd_id,
	cbe_type.pty		cbe_type,
	dbo.uf_PROPERTY_OF_CLASS(cbe.oid,'$CARDNLTY') cbe_cardinality,
	dbo.uf_PROPERTY_OF_CLASS(cbe.oid,'$DIM_TYP') dim_set,
	dbo.uf_descriptor_value_string(cbe.oid,'$DEFN') cbe_definition,
	dbo.UF_GETPARENTNAME('$CMP_DIM',cbe.oid) dimension_name,
	dbo.uf_getparent('$CMP_DIM',cbe.oid) dimension_oid,
  	cls_cust.thing2 custom_table_id,
	(SELECT a.text_value
	 FROM   attributet a
	 WHERE  a.subject = cls_cust.thing2
	 AND    a.class_id = '$SYS_LBL'
	 and a.start_date  <= getdate()
	 and a.end_date > getdate()
  	) custom_table_name,
	cbe.dt_on_or_after start_date,
	cbe.dt_before end_date
FROM
	wos_all AS cbe 
	JOIN property_details cbe_type
	ON   cbe_type.obj = cbe.OID
	AND  cbe_type.cls = '$CBE_TYPE'
	AND  cbe_type.pty = '$CUST_CBE'
	AND  cbe_type.dt_on_or_after <= getdate()
	AND  cbe_type.dt_before > getdate()
  	JOIN thingt cls_cust
  	ON   cls_cust.thing3 = cbe.oid
  	AND  cls_cust.thing1 = '$CLS_CUST'
	AND  cls_cust.start_date  <= getdate()
	AND  cls_cust.end_date > getdate()
WHERE cbe.obj_typ = '$CBE'
AND   cbe.dt_on_or_after <= getdate()
AND   cbe.dt_before > getdate()

