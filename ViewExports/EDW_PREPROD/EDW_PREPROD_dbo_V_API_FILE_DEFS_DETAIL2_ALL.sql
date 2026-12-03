

CREATE VIEW dbo.V_API_FILE_DEFS_DETAIL2_ALL AS
SELECT 
	ifd.default_name 		ifd_name,
	ifd_assoc.ads_name	ads_name,
	ifd.oid			ifd_id,
	ifd_assoc.ads_id		ads_id,
	dbo.uf_descriptor_value_string_as_at(ifd.oid,
							'$DEFN',
							CASE WHEN ifd.dt_before > convert(datetime,'9999-12-30',20)
						 		THEN convert(datetime,'9999-12-30',20)
			          	  	 	ELSE 
								ifd.dt_before
					   		END) ifd_definition,
	ifd.dt_on_or_after start_date,
	ifd.dt_before end_date
FROM 
	wos_all_history AS ifd
	JOIN v_api_file_defs_detail_all AS ifd_assoc
	ON   ifd_assoc.ifd_id=ifd.oid
WHERE
	ifd.obj_typ ='$IFD'
UNION ALL
SELECT 
	ifd.default_name 	ifd_name,
	''			ads_name,
	ifd.oid		ifd_id,
	''			ads_id,
	dbo.uf_descriptor_value_string_as_at(ifd.oid,
							'$DEFN',
							CASE WHEN ifd.dt_before > convert(datetime,'9999-12-30',20)
						 		THEN convert(datetime,'9999-12-30',20)
			          	  	 	ELSE 
								ifd.dt_before
					   		END) ifd_definition,
	ifd.dt_on_or_after start_date,
	ifd.dt_before end_date
FROM 
	wos_all_history AS ifd
WHERE
      ifd.obj_typ = '$IFD'
  AND	NOT EXISTS (SELECT 'x' FROM v_api_file_defs_detail_all v WHERE v.ifd_id = ifd.oid)

