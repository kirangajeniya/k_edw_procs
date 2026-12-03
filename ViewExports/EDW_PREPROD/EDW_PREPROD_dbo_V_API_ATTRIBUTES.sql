
CREATE VIEW dbo.V_API_ATTRIBUTES AS 
SELECT  
 attrib.default_name attrib_name,
 attrib.oid  Attrib_id,
 dbo.uf_identifier_value(cbe_assoc.p_wo,'$NAME') cbe_name,
 cbe_assoc.p_wo cbe_id,
 CASE WHEN att_abo.p_wo IS NULL THEN 'CUSTOM CBE' ELSE 'REGULAR CBE' END cbe_type,
 dbo.uf_identifier_value(attrib.oid,'$SYS_LBL') system_label,
 dbo.UF_PROPERTY_OF_CLASS(attrib.oid,'$IC_TYPE') attrib_datatype,
 att_abo.p_wo table_id,
 dbo.uf_descriptor_value_string(attrib.oid,'$DEFN') attr_definition,
 cbe_assoc.display_order principal,
 attrib.dt_on_or_after start_date,
 attrib.dt_before end_date  
FROM  
  wos_all AS attrib
  JOIN abos AS cbe_assoc
  ON cbe_assoc.c_wo = attrib.oid
  AND cbe_assoc.ass_typ = '$RCD_CIC'
  LEFT OUTER JOIN abos AS att_abo
  ON att_abo.c_wo=cbe_assoc.p_wo
  AND att_abo.ass_typ = '$CMP_ATT'
WHERE  attrib.obj_typ = '$CLS_IC'
AND attrib.dt_on_or_after <= getdate()
AND attrib.dt_before > getdate()
UNION ALL 
SELECT 
 attrib.default_name attrib_name,
 attrib.oid attrib_id,
 dbo.uf_identifier_value(cbe_assoc.p_wo,'$NAME') cbe_name,
 cbe_assoc.p_wo cbe_id,
 CASE WHEN att_abo.p_wo IS NULL THEN 'CUSTOM CBE' ELSE 'REGULAR CBE' END cbe_type,
 dbo.uf_identifier_value(attrib.oid,'$SYS_LBL') system_label,
 '$NAM_SCM' attrib_datatype,
 att_abo.p_wo table_id,
 dbo.uf_descriptor_value_string(attrib.oid,'$DEFN') attr_definition,
 cbe_assoc.display_order principal,
 attrib.dt_on_or_after start_date,
 attrib.dt_before end_date 
FROM 
 wos_all AS attrib
 JOIN abos AS cbe_assoc
 ON   cbe_assoc.c_wo=attrib.oid
 AND  cbe_assoc.ass_typ = '$RCD_NS'
 LEFT OUTER JOIN abos AS att_abo   
 ON   att_abo.c_wo = cbe_assoc.p_wo
 AND  att_abo.ass_typ  = '$CMP_ATT'
 WHERE  attrib.obj_typ  ='$NAM_SCM'  
 AND    attrib.dt_on_or_after <= getdate()
 AND    attrib.dt_before > getdate() 
UNION ALL 
SELECT 
 cbe.default_name attrib_name,
 cbe.oid attrib_id,
 cbe.default_name cbe_name,
 cbe.oid cbe_id,
 CASE WHEN att_abo.p_wo IS NULL THEN 'CUSTOM CBE' ELSE 'REGULAR CBE' END cbe_type,
 'BE_NAME' system_label,
 '$NAME' attrib_datatype,
 att_abo.p_wo table_id,
 dbo.uf_descriptor_value_string(cbe.oid,'$DEFN') attr_definition,
 0 principal,
 cbe.dt_on_or_after start_date,
 cbe.dt_before end_date 
FROM 
 wos_all AS cbe
 LEFT OUTER JOIN abos AS att_abo   
 ON  att_abo.c_wo=cbe.oid
 AND att_abo.ass_typ = '$CMP_ATT'
 AND att_abo.dt_on_or_after <= getdate()
 AND att_abo.dt_before > getdate()
 WHERE cbe.obj_typ = '$CBE'
 AND cbe.dt_on_or_after <= getdate()
 AND cbe.dt_before > getdate()

