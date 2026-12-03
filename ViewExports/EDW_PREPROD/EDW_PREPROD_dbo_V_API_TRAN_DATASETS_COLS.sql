
-- 16/12/2003 Replace view with version from consultants 

CREATE VIEW dbo.V_API_TRAN_DATASETS_COLS AS
SELECT 
	v.*,
	dim.default_name 	object_name,
  	isnull(dbo.uf_identifier_value(role.c_wo,'$SYS_LBL'), 
  		  dbo.uf_identifier_value(dim.oid,'$SYS_LBL')
	       ) object_label, 
	CASE 	WHEN tds_type.pty = '$TDS_CUST' THEN
				dbo.uf_identifier_value(ads_col.oid,'$SYS_LBL')
		WHEN tds_type.pty = '$TDS_GEN' THEN 	
				dbo.uf_identifier_value(dim.oid,'$SYS_LBL') +
					CASE WHEN role.c_wo is null 
						THEN '' 
					ELSE '_' +
						dbo.uf_identifier_value(role.c_wo,'$SYS_LBL')
					END 
	END column_label,
  	CASE tds_type.pty WHEN '$TDS_CUST'
				 THEN
  			     (select text_val 
				from descriptor_details dd
				where dd.obj=ads_col.oid 
				and   dd.cls='$UOM_COL' 
				and   dd.dt_on_or_after <= getdate()
				and   dd.dt_before  > getdate()
				) 
  				WHEN '$TDS_GEN'
				 THEN
  				   	dbo.uf_identifier_value(dim.oid,'$SYS_LBL') + 
					CASE WHEN role.c_wo IS null 
						THEN '' 
					ELSE '_' +
						dbo.uf_identifier_value(role.c_wo,'$SYS_LBL')
					END 
  	END  uom_column_label, 
	dim.oid		object_id,
	dim.obj_typ		object_type,
	dim_assoc.ass_typ	ass_typ,
	ads_col.oid		col_id,
  	ISNULL(role.c_wo,'$NO_ROLE') role_id
  FROM 
      v_api_tran_datasets as v 
  	JOIN abos as ads_col_assoc
  	ON   ads_col_assoc.p_wo = v.tds_id
  	AND  ads_col_assoc.ass_typ='$CMP_ADS' 
	AND  ads_col_assoc.dt_on_or_after <= getdate()
	AND  ads_col_assoc.dt_before  > getdate()
  	JOIN wos_all as ads_col 
  	ON   ads_col.oid = ads_col_assoc.c_wo
  	AND  ads_col.obj_typ='$AD_COL' 
  	LEFT OUTER JOIN abos as dim_assoc 
  	ON   dim_assoc.p_wo = ads_col.oid
  	AND  dim_assoc.ass_typ IN ('$ASS_DIM','$ASS_MSR') 
	AND  dim_assoc.dt_on_or_after <= getdate()
	AND  dim_assoc.dt_before  > getdate()	
  	LEFT OUTER JOIN wos_all as dim
   	ON   dim.oid = dim_assoc.c_wo
  	AND  dim.obj_typ IN ('$CBE','$CDI','$CSD') 
	AND  dim.dt_on_or_after <= getdate()
	AND  dim.dt_before  > getdate()	
  	JOIN property_details as tds_type 
	ON   tds_type.obj = v.tds_id
      AND  tds_type.cls='$TDS_TYP' 
  	LEFT OUTER JOIN 
		(SELECT p_wo,c_wo, dt_on_or_after, dt_before FROM abos 
  	 	 WHERE ass_typ='$ASS_ROLE' 
  		) as role 
  	ON  role.p_wo = ads_col.oid
	AND role.dt_on_or_after <= getdate()
	AND role.dt_before  > getdate()	

