

/********************************************/
/*       V21. Folders                       */
/********************************************/
/*

Description:

Folders

*/


CREATE VIEW dbo.V_API_FOLDERS_ALL AS
SELECT
	fldr.default_name		folder_name,
	parent.default_name	parent_name,
	fldr.oid			folder_id,
	parent.oid			parent_id,
	parent.obj_typ		parent_type,
	fldr_assoc.oid		assoc_id,
	dbo.uf_descriptor_value_string_as_at(fldr.oid,
							 '$DEFN',
					  		 CASE WHEN fldr.dt_before > convert(datetime,'9999-12-30',20) 
						  		 THEN convert(datetime,'9999-12-30',20)
			          	  		 ELSE fldr.dt_before
					  		 END) folder_definition,
	fldr.dt_on_or_after 	start_date,
	fldr.dt_before	  	end_date,
	fldr.name_dt_on_or_after name_start_date,
	fldr.name_dt_before	name_end_date
FROM
	wos_all_history AS fldr
	JOIN abos AS fldr_assoc
	ON   fldr_assoc.c_wo = fldr.oid
	JOIN wos_all AS parent
	ON   parent.oid = fldr_assoc.p_wo
WHERE
	    fldr.obj_typ = '$FOLDER'

