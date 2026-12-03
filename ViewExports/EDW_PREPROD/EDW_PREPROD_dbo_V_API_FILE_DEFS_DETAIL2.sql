

CREATE VIEW dbo.V_API_FILE_DEFS_DETAIL2 AS
SELECT 
	ifd.default_name 		ifd_name,
	ifd_assoc.ads_name	ads_name,
	ifd.oid			ifd_id,
	ifd_assoc.ads_id		ads_id,
	dbo.uf_descriptor_value_string(ifd.oid,'$DEFN') ifd_definition,
	ifd.dt_on_or_after start_date,
	ifd.dt_before end_date
FROM 
	wos_all AS ifd
	JOIN v_api_file_defs_detail AS ifd_assoc
	ON   ifd_assoc.ifd_id=ifd.oid
WHERE
	ifd.obj_typ ='$IFD'
AND 	ifd.dt_on_or_after <= getdate()
AND 	ifd.dt_before > getdate()
UNION ALL
SELECT 
	ifd.default_name 	ifd_name,
	''			ads_name,
	ifd.oid		ifd_id,
	''			ads_id,
	dbo.uf_descriptor_value_string(ifd.oid,'$DEFN') ifd_definition,
	ifd.dt_on_or_after start_date,
	ifd.dt_before end_date
FROM 
	wos_all AS ifd
WHERE
      ifd.obj_typ = '$IFD'
AND 	ifd.dt_on_or_after <= getdate()
AND 	ifd.dt_before > getdate()
AND	NOT EXISTS (SELECT 'x' FROM v_api_file_defs_detail v WHERE v.ifd_id = ifd.oid)

