
CREATE VIEW dbo.V_API_BE AS
SELECT
	be.default_name		be_name,
	be.oid			be_id,	
	dbo.uf_descriptor_value_string(be.oid,'$DEFN') be_definition,
	be.record_creation	batch_id,
      dbo.uf_identifier_value(cbe_assoc.p_wo,'$NAME') cbe_name,
	cbe_assoc.p_wo		cbe_id,
	be.dt_on_or_after	start_date,
	be.dt_before		end_date
FROM
	wos_all AS be
	JOIN abos AS cbe_assoc
	ON   cbe_assoc.c_wo = be.oid
	AND  cbe_assoc.ass_typ='$CLSN_BE'
	AND  cbe_assoc.dt_on_or_after <= getdate()
	AND  cbe_assoc.dt_before  > 	getdate()
WHERE
	be.obj_typ='$BE'
AND	be.dt_on_or_after <= getdate()
AND   be.dt_before > getdate()

