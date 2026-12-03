
/********************************************/
/*       V11. BE's                          */
/********************************************/
/*

Description:

Information on BE's.

BE's and CBE, not attributes, they are handled below.

*/

CREATE VIEW dbo.V_API_BE_ALL AS
SELECT
	be.default_name		be_name,
	be.oid			be_id,	
	dbo.uf_descriptor_value_string_as_at(be.oid,
					  		'$DEFN',
							CASE WHEN be.dt_before > convert(datetime,'9999-12-30',20)
						 		THEN convert(datetime,'9999-12-30',20)
			          	  	 	ELSE 
								     be.dt_before
					   		END) be_definition,
	be.record_creation	batch_id,
      dbo.uf_identifier_value_as_at(cbe_assoc.p_wo,
				  	  	'$NAME',
						CASE WHEN be.dt_before > convert(datetime,'9999-12-30',20)
						 	THEN convert(datetime,'9999-12-30',20)
			          	  	ELSE 
							     be.dt_before
					   	END) cbe_name,
	cbe_assoc.p_wo		cbe_id,
	be.dt_on_or_after		start_date,
	be.dt_before		end_date,
	be.name_dt_on_or_after	name_start_date,
	be.name_dt_before		name_end_date
FROM
	wos_all_history AS be
	JOIN abos AS cbe_assoc
	ON   cbe_assoc.c_wo = be.oid
	AND  cbe_assoc.ass_typ='$CLSN_BE'
WHERE
	be.obj_typ='$BE'

