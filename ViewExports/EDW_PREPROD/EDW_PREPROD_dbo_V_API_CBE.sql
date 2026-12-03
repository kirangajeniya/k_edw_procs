
CREATE VIEW dbo.V_API_CBE AS
SELECT
	cbe.default_name 		cbe_name,
	cbe.oid			cbe_id,	
	dbo.uf_identifier_value(cbe.oid,'$SYS_LBL') cbe_system_label,
	dbo.uf_getparent('$CLSN_CBE',cbe.oid) supertype_id,
	dbo.uf_getparent('$CMP_CSD',cbe.oid) csd_id,
	cbe_type.pty		cbe_type,
	dbo.uf_PROPERTY_OF_CLASS(cbe.oid,'$CARDNLTY') cbe_cardinality,
	dbo.uf_PROPERTY_OF_CLASS(cbe.oid,'$DIM_TYP') dim_set,
	dbo.uf_getparent('$MAP_COMP',cbe.oid)  map_table_id,
	dbo.uf_identifier_value(
 	       dbo.uf_getparent('$MAP_COMP',cbe.oid),'$SYS_LBL') map_table_name,
	dbo.uf_getparent('$CMP_ATT',cbe.oid)  att_table_id,
	dbo.uf_identifier_value(
		dbo.uf_getparent('$CMP_ATT',cbe.oid),'$SYS_LBL') att_table_name,
	dbo.uf_descriptor_value_string(cbe.oid,'$DEFN') cbe_definition,
	dbo.UF_GETPARENTNAME('$CMP_DIM',cbe.oid) dimension_name,
	dbo.uf_getparent('$CMP_DIM',cbe.oid) dimension_oid,
	dbo.uf_getparent('$CLS_CUST',cbe.oid)  st_table_id,   
	dbo.uf_identifier_value(dbo.uf_getparent('$CLS_CUST',cbe.oid),'$ST_TB_NM') st_table_name,
	cbe.dt_on_or_after start_date,
	cbe.dt_before end_date
FROM
	wos_all AS cbe 
	LEFT OUTER JOIN
	 (SELECT att.object_id oid, att.start_date dt_on_or_after, att.end_date dt_before, att.subject obj, att.pty pty
	  FROM   attributet att
	  WHERE  att.pty IN ('$CLDR_SPC','$CLDR_TYP','$CURR_BE','$CURR_DISP','$CURR_STRD','$DOC_BE','$TIME_BE','$TIME_REL','$TRAN_TYPE','$UOM_BE','$USER_GRP','$USER')
	  AND    att.value_type = 'Y' ) cbe_type
	 ON  cbe.oid=cbe_type.obj
	 AND cbe_type.dt_before > getdate()
	 AND cbe_type.dt_on_or_after <= getdate()
WHERE
	cbe.obj_typ   = '$CBE'
AND   cbe.dt_on_or_after <= getdate()
AND   cbe.dt_before > getdate()

