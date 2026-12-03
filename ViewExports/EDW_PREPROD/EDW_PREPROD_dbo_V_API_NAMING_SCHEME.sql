

CREATE VIEW dbo.V_API_NAMING_SCHEME AS
SELECT  
	attrib.oid              naming_scheme_id,
      attrib.default_name     naming_scheme_name,
      cbe_assoc.p_wo          cbe_id,
      cbe_assoc.display_order principal,
	attrib.dt_on_or_after   start_date,
	attrib.dt_before	end_date
FROM    abos                   cbe_assoc,
        abos                   att_abo,
        wos_all        attrib
where   cbe_assoc.ass_typ   = '$RCD_NS'
  and   attrib.oid          = cbe_assoc.c_wo
  and   cbe_assoc.dt_on_or_after <= getdate()
  and   cbe_assoc.dt_before  > getdate()
  and   attrib.obj_typ      = '$NAM_SCM'  
  and   attrib.dt_on_or_after <= getdate()
  and   attrib.dt_before > getdate()
  and   att_abo.c_wo        = cbe_assoc.p_wo  
  and   att_abo.ass_typ     = '$CMP_ATT'

