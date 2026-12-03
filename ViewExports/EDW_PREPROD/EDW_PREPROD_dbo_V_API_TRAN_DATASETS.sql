
-- Sep 2007 for 8.4, fix problem with warehouse section reporting

CREATE VIEW dbo.V_API_TRAN_DATASETS AS
SELECT
	ads.default_name 			tds_name,
	cot.default_name			cot_name,
	ads.oid				tds_id,
	cot.oid				cot_id,
	dbo.uf_identifier_value(ads.oid,'$SYS_LBL')	 system_label,
	dbo.uf_identifier_value(whs.oid,'$SYS_LBL')	 warehouse_section_table,
	whs.default_name			warehouse_section_name,
	whs.oid				warehouse_section_id,
	dbo.uf_descriptor_value_string(ads.oid,'$DEFN')    tds_definition,
	tds_type.pty tds_type,
  	case tds_type.pty 
		when '$TDS_GEN' then null
		when '$TDS_CUST' then
						(select text_val from descriptor_details 
						 where cls='$TBL_NAM' 
						 and obj=ads.oid 
						 and dt_on_or_after  <= getdate()
						 and dt_before > getdate()
						)
	else ''
	end  custom_table,
	ads.dt_on_or_after start_date,
	ads.dt_before end_date
FROM 
	wos_all as ads
	JOIN abos as cot_assoc
	ON   cot_assoc.c_wo = ads.oid
	AND  cot_assoc.ass_typ='$CLS_ADS'
	AND  cot_assoc.dt_on_or_after <= getdate()
	AND  cot_assoc.dt_before  > getdate()
	JOIN wos_all as cot
	ON   cot.oid = cot_assoc.p_wo
      AND  cot.obj_typ='$CLS_TRN'
	LEFT OUTER JOIN
	(SELECT whs_assoc.c_wo assoc_oid, whs1.default_name,whs1.oid
	 FROM   abos whs_assoc
	 JOIN   wos_all whs1
  	 ON     whs1.oid = whs_assoc.p_wo
       WHERE  whs_assoc.ass_typ = '$CMP_WHS'
	 AND    whs_assoc.dt_on_or_after <= getdate()
	 AND    whs_assoc.dt_before  > getdate()	
	) whs
	ON   whs.assoc_oid = ads.oid  
      JOIN property_details as tds_type    
	ON   tds_type.obj = ads.oid
  	AND tds_type.cls='$TDS_TYP' 
WHERE
	ads.obj_typ='$ADSET'
AND   ads.dt_on_or_after <= getdate()
AND   ads.dt_before > getdate()

