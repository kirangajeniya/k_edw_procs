
/********************************************/
/*       V12. NAM SCM                       */
/********************************************/
/*

Description:

Information on naming schemes and attribute classes.

Includes data types for the attributes and the cbe they relate to. 

*/

/* 28th August 2002 - New view with naming schemes only */


CREATE VIEW dbo.V_API_NAMING_SCHEME_ALL AS
SELECT  
	attrib.oid              naming_scheme_id,
      attrib.default_name     naming_scheme_name,
      cbe_assoc.p_wo          cbe_id,
      cbe_assoc.display_order principal,
	attrib.dt_on_or_after   start_date,
	attrib.dt_before	end_date
FROM    abos                   cbe_assoc,
        abos                   att_abo,
        wos_all_history        attrib
where   cbe_assoc.ass_typ   = '$RCD_NS'
  and   attrib.oid          = cbe_assoc.c_wo
  and   attrib.obj_typ      = '$NAM_SCM'  
  and   att_abo.c_wo        = cbe_assoc.p_wo  
  and   att_abo.ass_typ     = '$CMP_ATT'

