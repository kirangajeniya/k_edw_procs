
CREATE VIEW dbo.V_API_FOLDERS AS
SELECT
	fldr.default_name		folder_name,
	parent.default_name	parent_name,
	fldr.oid			folder_id,
	parent.oid			parent_id,
	parent.obj_typ		parent_type,
	fldr_assoc.oid		assoc_id,
	dbo.uf_descriptor_value_string(fldr.oid,'$DEFN') folder_definition,
	fldr.dt_on_or_after 	start_date,
	fldr.dt_before	  	end_date
FROM
	wos_all AS fldr
	JOIN abos AS fldr_assoc
	ON   fldr_assoc.c_wo = fldr.oid
	AND  fldr_assoc.dt_on_or_after <= getdate()
	AND  fldr_assoc.dt_before  > getdate()	
	JOIN wos_all AS parent
	ON   parent.oid = fldr_assoc.p_wo
	AND  parent.dt_on_or_after <= getdate()
	AND  parent.dt_before  > getdate()	
WHERE
	fldr.obj_typ = '$FOLDER'
AND 	fldr.dt_on_or_after <= getdate()
AND   fldr.dt_before > getdate()	

