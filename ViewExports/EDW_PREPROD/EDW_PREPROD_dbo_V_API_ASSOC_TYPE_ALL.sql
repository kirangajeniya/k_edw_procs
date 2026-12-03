
/*

Description:

Full details for association types using RPOR.

Includes cardinality, parent and child roles.

*/


CREATE VIEW dbo.V_API_ASSOC_TYPE_ALL AS
SELECT
	c.assoc_type,
	c.assoc_type_name,
	c.cbe 		child_cbe_name,
	p.cbe 		parent_cbe_name,
	CASE p.card
		WHEN '$ONE' THEN'Mandatory'
		WHEN '$0_OR_1' THEN 'Optional'
		WHEN '$MANY' THEN	'Many to Many'
	END Cardinality,
	dbo.uf_property_of_class_as_at(p.relshp,
						'$ASS_RANK',
						CASE WHEN p.end_date > convert(datetime,'9999-12-30',20) 
							THEN convert(datetime,'9999-12-30',20)
			          		ELSE p.end_date
						END)  princip,
	dbo.uf_property_of_class_as_at(p.cbe_id,
						'$DIM_TYP',
						CASE WHEN p.end_date > convert(datetime,'9999-12-30',20) 
							THEN convert(datetime,'9999-12-30',20)
			          		ELSE p.end_date
						END)   dimset,
	dbo.uf_property_of_class_as_at(p.cbe_id,
						'$CARDNLTY',
						CASE WHEN p.end_date > convert(datetime,'9999-12-30',20) 
							THEN convert(datetime,'9999-12-30',20)
			          		ELSE p.end_date
						END)  dim_many,
	c.cbe_id 		child_cbe_id,
	c.obj_pop		child_obj_pop,
	c.rpor		child_rpor,
	c.relshp		child_relshp,
	c.card		child_cardinality,
	p.cbe_id 		parent_cbe_id,
	p.obj_pop		parent_obj_pop,
	p.rpor		parent_rpor,
	p.relshp		parent_relshp,
	p.card		parent_cardinality,
	p.start_date	start_date,
	p.end_date		end_date
FROM	
	     v_api_assoc_info_all AS c
	JOIN v_api_assoc_info_all AS p
	ON   c.assoc_type=p.assoc_type
WHERE 
	    c.rel_type='$CHILD'
	AND p.rel_type='$PARENT'

