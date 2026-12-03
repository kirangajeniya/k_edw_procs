

/********************************************/
/*       V6. ADS                            */
/********************************************/
/*

Description:

Information on Analysis Datasets.
Details the analysis dataset name and system label, warehouse section
and class of transaction.

*/

-- 16/12/2003 Replace view with version from consultants 

-- Sep 2007 for 8.4, fix problem with warehouse section reporting

CREATE VIEW dbo.V_API_TRAN_DATASETS_ALL AS
SELECT
	ads.default_name 			tds_name,
	cot.default_name			cot_name,
	ads.oid				tds_id,
	cot.oid				cot_id,
	dbo.uf_identifier_value_as_at(ads.oid,
						'$SYS_LBL',
						CASE WHEN ads.dt_before > convert(datetime,'9999-12-30',20)
						 	THEN convert(datetime,'9999-12-30',20)
			          	  	ELSE 
							ads.dt_before
					   	END)	 system_label,
	dbo.uf_identifier_value_as_at(whs.oid,
						'$SYS_LBL',
						CASE WHEN ads.dt_before > convert(datetime,'9999-12-30',20)
						 	THEN convert(datetime,'9999-12-30',20)
			          	  	ELSE 
							ads.dt_before
					   	END) warehouse_section_table,
	whs.default_name			warehouse_section_name,
	whs.oid				warehouse_section_id,
	dbo.uf_descriptor_value_string_as_at(ads.oid,
							 '$DEFN',
							 CASE WHEN ads.dt_before > convert(datetime,'9999-12-30',20)
						 		THEN convert(datetime,'9999-12-30',20)
			          	  		 ELSE 
								ads.dt_before
					   		 END) tds_definition,
	tds_type.pty tds_type,
  	case tds_type.pty 
		when '$TDS_GEN' then null
		when '$TDS_CUST' then
						(select text_val from descriptor_details 
						 where cls='$TBL_NAM' 
						 and obj=ads.oid 
						)
	else ''
	end  custom_table,
	ads.dt_on_or_after start_date,
	ads.dt_before end_date
FROM 
	wos_all_history as ads
	JOIN abos as cot_assoc
	ON   cot_assoc.c_wo = ads.oid
	AND  cot_assoc.ass_typ='$CLS_ADS'
	JOIN wos_all as cot
	ON   cot.oid = cot_assoc.p_wo
      AND  cot.obj_typ='$CLS_TRN'
	LEFT OUTER JOIN
	(SELECT whs_assoc.c_wo assoc_oid, whs1.default_name,whs1.oid
	 FROM   abos whs_assoc
	 JOIN   wos_all whs1
  	 ON     whs1.oid = whs_assoc.p_wo
       WHERE  whs_assoc.ass_typ = '$CMP_WHS'
	) whs
	ON   whs.assoc_oid = ads.oid  
      JOIN property_details as tds_type    
	ON   tds_type.obj = ads.oid
  	AND tds_type.cls='$TDS_TYP' 
WHERE
	ads.obj_typ='$ADSET'

