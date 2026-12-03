

/********************************************/
/*       V9. CBE's                           */
/********************************************/
/*

Description:

Information on CBE's.

CBE details including system label, supertype, csd, type and cardinality.

05/06/03 - Correct problem with date check on cbe_type on this view and v_api_cbe

*/


CREATE VIEW dbo.V_API_CBE_ALL AS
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
	dbo.uf_getparent('$MAP_COMP',cbe.oid)  map_table_id,
	dbo.uf_identifier_value(
 	       dbo.uf_getparent('$MAP_COMP',cbe.oid),'$SYS_LBL') map_table_name,
	dbo.uf_getparent('$CMP_ATT',cbe.oid)  att_table_id,
	dbo.uf_identifier_value(
		dbo.uf_getparent('$CMP_ATT',cbe.oid),'$SYS_LBL') att_table_name,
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
	dbo.uf_getparent('$CLS_CUST',cbe.oid)  st_table_id,   
	dbo.uf_identifier_value(dbo.uf_getparent('$CLS_CUST',cbe.oid),'$ST_TB_NM') st_table_name,
	cbe.dt_on_or_after start_date,
	cbe.dt_before end_date,
	cbe.name_dt_on_or_after name_start_date,
	cbe.name_dt_before name_end_date
FROM
	wos_all_history AS cbe 
	LEFT OUTER JOIN
	 (SELECT att.object_id oid, att.start_date dt_on_or_after, att.end_date dt_before, att.subject obj, att.pty pty
	  FROM   attributet att
	  WHERE  att.pty IN ('$CLDR_SPC','$CLDR_TYP','$CURR_BE','$CURR_DISP','$CURR_STRD','$DOC_BE','$TIME_BE','$TIME_REL','$TRAN_TYPE','$UOM_BE','$USER_GRP','$USER')
	  AND    att.value_type = 'Y' ) cbe_type
	 ON cbe.oid=cbe_type.obj
WHERE
	cbe.obj_typ   = '$CBE'

