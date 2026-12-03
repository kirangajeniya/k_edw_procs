
/********************************************/
/*       V14. Assocs                       */
/********************************************/
/*

Description:

Basic information needed for the full query below.

*/

CREATE VIEW dbo.V_API_ASSOC_INFO_ALL AS
SELECT 
	ass_type.oid		assoc_type,
	ass_type.default_name 	assoc_type_name	,
	dbo.uf_identifier_value_as_at(obj_pop.with_respect_to,
						'$NAME',
						CASE WHEN ass_type.dt_before > convert(datetime,'9999-12-30',20) 
					  	 	THEN convert(datetime,'9999-12-30',20)
			        		ELSE ass_type.dt_before
				  		END) cbe,
	obj_pop.with_respect_to	cbe_id,
	obj_pop.oid			obj_pop,
	rpor.oid			rpor,
	relshp.oid			relshp,
	relshp.p_c			rel_type,
	dbo.UF_PROPERTY_OF_CLASS_AS_AT(relshp.oid,
						'$CARDNLTY',
						CASE WHEN ass_type.dt_before > convert(datetime,'9999-12-30',20) 
					  	 	THEN convert(datetime,'9999-12-30',20)
			        		ELSE ass_type.dt_before
				  		END) card,
	ass_type.dt_on_or_after 	start_date,
	ass_type.dt_before 		end_date
FROM	
	ass_typs ass_type
	JOIN abos AS abo
	ON   abo.oid = ass_type.parallels_abo
	JOIN relshps AS relshp
 	ON   relshp.with_ass_of = ass_type.oid
  	AND  relshp.dt_on_or_after <= ass_type.dt_before
	AND  relshp.dt_before  > CASE WHEN ass_type.dt_before > convert(datetime,'9999-12-30',20) 
						  THEN convert(datetime,'9999-12-30',20)
			          	 ELSE ass_type.dt_before
				    	 END	
	JOIN rpors AS rpor
	ON   rpor.in_rel = relshp.oid
  	AND  rpor.dt_on_or_after <= ass_type.dt_before
	AND  rpor.dt_before  > CASE WHEN ass_type.dt_before > convert(datetime,'9999-12-30',20) 
						  THEN convert(datetime,'9999-12-30',20)
			           ELSE ass_type.dt_before
				     END	
	JOIN obj_pops AS obj_pop
	ON   obj_pop.oid = rpor.with_obj_or_typ
  	AND  obj_pop.dt_on_or_after <= ass_type.dt_before
	AND  obj_pop.dt_before  > CASE WHEN ass_type.dt_before > convert(datetime,'9999-12-30',20) 
						  THEN convert(datetime,'9999-12-30',20)
			          	  ELSE ass_type.dt_before
				    	  END	
	JOIN thingt AS cbe
	ON   cbe.object_id=obj_pop.with_respect_to
	AND  cbe.thing1 IN ('$CBE','$CSD')
  	AND  cbe.start_date <= ass_type.dt_before
	AND  cbe.end_date  > CASE WHEN ass_type.dt_before > convert(datetime,'9999-12-30',20) 
						THEN convert(datetime,'9999-12-30',20)
			         ELSE ass_type.dt_before
				   END	

