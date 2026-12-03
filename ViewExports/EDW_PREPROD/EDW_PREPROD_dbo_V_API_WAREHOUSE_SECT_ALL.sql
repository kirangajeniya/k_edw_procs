
/********************************************/
/*       V22. Warehouse Sections            */
/********************************************/
/*

Description:

Warehouse Sections

*/

CREATE VIEW dbo.V_API_WAREHOUSE_SECT_ALL AS
SELECT
	whs.default_name 	whs_name,
	whs.oid			whs_id,	
	dbo.uf_identifier_value_as_at(whs.oid,
						'$SYS_LBL',
					  	CASE WHEN whs.dt_before > convert(datetime,'9999-12-30',20) 
						  	THEN convert(datetime,'9999-12-30',20)
			          	  	ELSE whs.dt_before
					  	END) whs_system_label,
	dbo.uf_descriptor_value_string_as_at(whs.oid,
							 '$DEFN',
					  		CASE WHEN whs.dt_before > convert(datetime,'9999-12-30',20) 
						  		THEN convert(datetime,'9999-12-30',20)
			          	  		ELSE whs.dt_before
					  		END) whs_definition,
	whs.dt_on_or_after	start_date,
	whs.dt_before		end_date
FROM
	wos_all_history 			whs
WHERE
	    whs.obj_typ='$IWHSECT'

