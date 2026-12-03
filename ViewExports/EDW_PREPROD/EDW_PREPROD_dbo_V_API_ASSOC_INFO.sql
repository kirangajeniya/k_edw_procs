

CREATE VIEW dbo.V_API_ASSOC_INFO AS
SELECT 
	ass_type.oid		assoc_type,
	ass_type.default_name 	assoc_type_name	,
	dbo.uf_identifier_value(obj_pop.with_respect_to,'$NAME') cbe,
	obj_pop.with_respect_to	cbe_id,
	obj_pop.oid			obj_pop,
	rpor.oid			rpor,
	relshp.oid			relshp,
	relshp.p_c			rel_type,
	dbo.UF_PROPERTY_OF_CLASS(relshp.oid,'$CARDNLTY') card,
	ass_type.dt_on_or_after 	start_date,
	ass_type.dt_before 		end_date
FROM	
	ass_typs ass_type
	JOIN abos AS abo
	ON   abo.oid = ass_type.parallels_abo
	JOIN relshps AS relshp
 	ON   relshp.with_ass_of = ass_type.oid
  	AND  relshp.dt_on_or_after <= getdate()
	AND  relshp.dt_before  > getdate()	
	JOIN rpors AS rpor
	ON   rpor.in_rel = relshp.oid
  	AND  rpor.dt_on_or_after <= getdate()
	AND  rpor.dt_before  > getdate()	
	JOIN obj_pops AS obj_pop
	ON   obj_pop.oid = rpor.with_obj_or_typ
  	AND  obj_pop.dt_on_or_after <= getdate()
	AND  obj_pop.dt_before  > getdate()	
	JOIN thingt AS cbe
	ON   cbe.object_id=obj_pop.with_respect_to
	AND  cbe.thing1 IN ('$CBE','$CSD')
  	AND  cbe.start_date <= getdate()
	AND  cbe.end_date  > getdate()	
WHERE
	ass_type.dt_on_or_after <= getdate()
AND	ass_type.dt_before > getdate()

