

CREATE VIEW dbo.V_API_ATTRIBUTES_ALL AS  
SELECT    
	attrib.default_name  attrib_name,   
	attrib.oid  Attrib_id,   
	dbo.uf_identifier_value_as_at(cbe_assoc.p_wo,'$NAME',        
			CASE WHEN attrib.dt_before > convert(datetime,'9999-12-30',20)             
			     THEN convert(datetime,'9999-12-30',20)               
			ELSE attrib.dt_before          
			END) cbe_name,   
	cbe_assoc.p_wo  cbe_id,   
 	CASE WHEN att_abo.p_wo IS NULL THEN 'CUSTOM CBE' ELSE 'REGULAR CBE' END cbe_type,
	dbo.uf_identifier_value_as_at(attrib.oid,'$SYS_LBL',
			CASE WHEN attrib.dt_before > convert(datetime,'9999-12-30',20)
				THEN convert(datetime,'9999-12-30',20)
			ELSE attrib.dt_before END) system_label, 
  	dbo.UF_PROPERTY_OF_CLASS_AS_AT(attrib.oid,'$IC_TYPE',
			CASE WHEN attrib.dt_before > convert(datetime,'9999-12-30',20) 
				THEN convert(datetime,'9999-12-30',20)
			ELSE attrib.dt_before END) attrib_datatype,   
	att_abo.p_wo   table_id,   
	dbo.uf_descriptor_value_string_as_at(attrib.oid,'$DEFN',
			CASE WHEN attrib.dt_before > convert(datetime,'9999-12-30',20) 
				THEN convert(datetime,'9999-12-30',20) 
			ELSE attrib.dt_before END) attr_definition,   
	cbe_assoc.display_order principal,   
	attrib.dt_on_or_after start_date,   
	attrib.dt_before end_date,   
	attrib.name_dt_on_or_after name_start_date,   
	attrib.name_dt_before name_end_date  
FROM  wos_all_history AS attrib   
	JOIN abos AS cbe_assoc   
	ON   cbe_assoc.c_wo = attrib.oid   
	AND  cbe_assoc.ass_typ = '$RCD_CIC'   
	LEFT OUTER JOIN abos AS att_abo   
	ON   att_abo.c_wo=cbe_assoc.p_wo   
	AND  att_abo.ass_typ = '$CMP_ATT'  
WHERE   attrib.obj_typ = '$CLS_IC'  
UNION ALL  
SELECT    
	attrib.default_name  attrib_name,   
	attrib.oid attrib_id,   
	dbo.uf_identifier_value_as_at(cbe_assoc.p_wo,'$NAME',
			CASE WHEN attrib.dt_before > convert(datetime,'9999-12-30',20)
				THEN convert(datetime,'9999-12-30',20)
			ELSE attrib.dt_before END) cbe_name,   
	cbe_assoc.p_wo   cbe_id,   
 	CASE WHEN att_abo.p_wo IS NULL THEN 'CUSTOM CBE' ELSE 'REGULAR CBE' END cbe_type,
	dbo.uf_identifier_value_as_at(attrib.oid,'$SYS_LBL',
				CASE WHEN attrib.dt_before > convert(datetime,'9999-12-30',20)
					THEN convert(datetime,'9999-12-30',20)
					ELSE attrib.dt_before END) system_label,
   	'$NAM_SCM' attrib_datatype,      
	att_abo.p_wo table_id,   
	dbo.uf_descriptor_value_string_as_at(attrib.oid,'$DEFN',
				CASE WHEN attrib.dt_before > convert(datetime,'9999-12-30',20) 
					THEN convert(datetime,'9999-12-30',20)
				ELSE attrib.dt_before END) attr_definition,   
	cbe_assoc.display_order principal,   
	attrib.dt_on_or_after start_date,   
	attrib.dt_before end_date,   
	attrib.name_dt_on_or_after name_start_date,   
	attrib.name_dt_before name_end_date  
FROM  wos_all_history AS attrib   
	JOIN abos AS cbe_assoc   
	ON   cbe_assoc.c_wo=attrib.oid   
	AND  cbe_assoc.ass_typ = '$RCD_NS'   
	LEFT OUTER JOIN abos AS att_abo   
	ON   att_abo.c_wo = cbe_assoc.p_wo   
	AND  att_abo.ass_typ  = '$CMP_ATT'  
WHERE   attrib.obj_typ  ='$NAM_SCM'  
UNION ALL  
SELECT    
	cbe.default_name   attrib_name,   
	cbe.oid   attrib_id,   
	cbe.default_name  cbe_name,   
	cbe.oid   cbe_id,   
 	CASE WHEN att_abo.p_wo IS NULL THEN 'CUSTOM CBE' ELSE 'REGULAR CBE' END cbe_type,
	'BE_NAME'   system_label,   
	'$NAME'   attrib_datatype,   
	att_abo.p_wo   table_id,   
	dbo.uf_descriptor_value_string_as_at(cbe.oid,'$DEFN',
			CASE WHEN cbe.dt_before > convert(datetime,'9999-12-30',20) 
				THEN convert(datetime,'9999-12-30',20)
			ELSE cbe.dt_before END) attr_definition,   
	0 principal,   
	cbe.dt_on_or_after start_date,   
	cbe.dt_before end_date,   
	cbe.name_dt_on_or_after name_start_date,   
	cbe.name_dt_before name_end_date  
FROM  wos_all_history AS cbe   
	LEFT OUTER JOIN abos AS att_abo   
	ON  att_abo.c_wo=cbe.oid  
	AND att_abo.ass_typ = '$CMP_ATT'
WHERE cbe.obj_typ = '$CBE'   

