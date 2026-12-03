
/* Added date filter as original view had no filtering */

CREATE VIEW dbo.V_API_META_ASSOC_INFO AS
SELECT 
	ma.oid			assoc_id,
	ma.default_name		assoc_name,
	v.default_name		obj_type_name,
	v.oid				obj_type_id,
	dbo.uf_property_of_class(rel.oid,'$CARDNLTY') card_id,
	rel.oid			rel_id,
	rel.p_c			rel_role,
	rpor.oid			rpor_id,
	ma.dt_on_or_after		start_date,
	ma.dt_before		end_date
FROM
	rpors AS rpor
	JOIN obj_typs AS v
	ON   v.oid=rpor.with_obj_or_typ
	JOIN relshps AS rel
	ON   rel.oid=rpor.in_rel
	JOIN ass_typs AS ma
	ON   ma.oid=rel.with_ass_of
WHERE
	ma.dt_before > getdate()
AND   ma.dt_on_or_after <= getdate()

