
CREATE VIEW kalido.att_CLM
AS


--    SELECT  CLM_CD COLLATE DATABASE_DEFAULT AS be_cd ,
--            CLM_NAME COLLATE DATABASE_DEFAULT AS be_name,
--			CAST(CLM_CLSD_DT AS DATE) AS [CLAIM_CLOSED_DATE],
--			CLM_MST_REF COLLATE DATABASE_DEFAULT AS [CLM_MSTR_REF],
--			CAST(DT_LOSS_FROM AS DATE) AS [DT_LOSS_FROM],
--			CAST(DT_LOSS_TO AS DATE) AS [DT_LOSS_TO],
--			CAST(EVNT_DT AS DATE) AS [EVNT_DT],
--			CAST(ADVSD_DT AS DATE) AS [ADVSD_DT],
--			CAST(ATTACH_DT AS DATE) AS [ATTCH_DT],
--			LOSS_BRKR_REF1 COLLATE DATABASE_DEFAULT AS [LOSS_BRKR_REF1],
--			LOSS_BRKR_REF2 COLLATE DATABASE_DEFAULT AS [LOSS_BRKR_REF2],
--			CAST(DT_LAST_MVMT AS DATE) AS [DT_LAST_MVMT],
--			CAST(DT_LAST_SEEN AS DATE) AS [DT_LAST_SEEN],
--			CAST(NEXT_REV_DT AS DATE) AS [NEXT_RVW_DT],
--			CAST(DT_LAST_UPDT AS DATE) AS [DT_LAST_UPDT],
--			ADVICE_TYPE_QUALIFIER COLLATE DATABASE_DEFAULT AS [ADVISE_TYPE_QUALIFIER],
--			cs.be_id AS [CLM_STAT],
--			ct.be_id AS [CLM_TYP],
--			la.be_id AS [LOSS_AREA],
--			lq.be_id AS [DT_LOSS_QUAL],
--			mp.be_id AS [MSTR_PLCY_PAREN4],
--			lc.be_id AS [LOSS_CAUSE],
--			ob.be_id AS [ORIGIN_BRCH],
--			sg.be_id AS [SBRGTN],
--			dr.be_id AS [DNL_RSN],
--			at.be_id AS [ACTN],
--			io.be_id AS [INTGRTD_OCC],
--			ng.be_id AS [NRTV_GRP],
--			ch.be_id AS [CLM_HNDLR],
--			la2.be_id AS [LOSS_ANAL2],
--			la3.be_id AS [LOSS_ANAL3],
--			la4.be_id AS [LOSS_ANAL4],
--			lv1.be_id AS [LVL1_CAT],
--			lv2.be_id AS [LVL2_CAT],
--			lv3.be_id AS [LVL3_CAT],
--			hb.be_id AS [HNDL_BRNCH],
--			ul.be_id AS [ULU],
--			CLMT.be_id AS [CLAIMANT],
--			NULL AS [CA],
--			lb.be_id AS [LB],
--			ech.be_id AS [ECH],
--			2 AS source_key
--FROM EDW_Staging..STG_CLM_CBE_Claim C
--LEFT JOIN EDW_PREPROD.cognos.att_clm_stat cs ON C.CLM_STAT_CD = cs.clm_status_cd AND cs.end_date = '9999-12-31'
--LEFT JOIN EDW_PREPROD.cognos.att_clm_typ ct ON C.CLM_TYPE_CD = ct.clm_type_cd AND ct.end_date = '9999-12-31'
--LEFT JOIN EDW_PREPROD.cognos.att_loss_area la ON C.LOSS_AREA_CD = la.loss_area_cd AND la.end_date = '9999-12-31'
--LEFT JOIN EDW_PREPROD.cognos.att_dt_loss_qual lq ON C.DT_LOSS_QUAL_CD = lq.dt_loss_qual_cd AND lq.end_date = '9999-12-31'
--LEFT JOIN EDW_PREPROD.cognos.att_mstr_plcy mp ON mp.mstr_plcy_cd = C.MSTR_PLCY_CD COLLATE DATABASE_DEFAULT AND c.source_key = mp.source_key
--LEFT JOIN EDW_PREPROD.cognos.att_loss_cause lc ON lc.loss_cause_cd = C.LOSS_CAUSE_CD AND lc.end_date = '9999-12-31'
--LEFT JOIN EDW_PREPROD.cognos.att_origin_brch ob ON ob.origin_brch_cd = C.ORGN_BRANCH_CD AND ob.end_date = '9999-12-31'
--LEFT JOIN EDW_PREPROD.cognos.att_sbrgtn sg ON sg.sbrgtn_cd = C.SBRGTN_CD AND sg.end_date = '9999-12-31'
--LEFT JOIN EDW_PREPROD.cognos.att_dnl_rsn dr ON dr.dnl_rsn_cd= C.DNL_REASON_CD AND dr.end_date = '9999-12-31'
--LEFT JOIN EDW_PREPROD.cognos.att_actn at ON at.actn_cd = C.ACTN_CD AND at.end_date = '9999-12-31'
--LEFT JOIN EDW_PREPROD.cognos.att_intgrtd_occ io ON io.intgrtd_occ_cd = C.INTGRTD_OCC_CD AND io.end_date = '9999-12-31'
--LEFT JOIN EDW_PREPROD.cognos.att_nrtv_grp ng ON ng.nrtv_grp_cd = C.NRTV_GRP_CD AND ng.end_date = '9999-12-31'
--LEFT JOIN EDW_PREPROD.cognos.att_clm_hndlr ch ON ch.clm_hndlr_cd = C.CLM_HNDLR_CD AND ch.end_date = '9999-12-31'
--LEFT JOIN EDW_PREPROD.cognos.att_loss_anal2 la2 ON la2.loss_anal2_cd = C.LOSS_ANLYS2_CD AND la2.end_date = '9999-12-31'
--LEFT JOIN EDW_PREPROD.cognos.att_loss_anal3 la3 ON la3.loss_anal3_cd = C.LOSS_ANLYS3_CD AND la3.end_date = '9999-12-31'
--LEFT JOIN EDW_PREPROD.cognos.att_loss_anal4 la4 ON la4.loss_anal4_cd = C.LOSS_ANLYS4_CD AND la4.end_date = '9999-12-31'
--LEFT JOIN EDW_PREPROD.cognos.att_lvl1_cat lv1 ON lv1.lvl1_cat_cd = C.LVL1_CAT_CD AND lv1.end_date = '9999-12-31'
--LEFT JOIN EDW_PREPROD.cognos.att_lvl2_cat lv2 ON lv2.lvl2_cat_cd = C.LVL2_CAT_CD AND lv2.end_date = '9999-12-31'
--LEFT JOIN EDW_PREPROD.cognos.att_lvl3_cat lv3 ON lv3.lvl3_cat_cd = C.LVL3_CAT_CD AND lv3.end_date = '9999-12-31'
--LEFT JOIN EDW_PREPROD.cognos.att_hndl_brnch hb ON hb.hndl_brnch_cd = C.HNDL_BRANCH_CD AND hb.end_date = '9999-12-31'
--LEFT JOIN EDW_PREPROD.cognos.att_ULU ul ON ul.ULU_cd = C.USR_LAST_UPDT_CD AND ul.end_date = '9999-12-31'
--LEFT JOIN EDW_PREPROD.cognos.att_CLAIMANT CLMT ON CLMT.CLMT_CODE = C.CLMT_CD AND CLMT.end_date = '9999-12-31'
----LEFT JOIN EDW_PREPROD.cognos.att_ca ca ON ca.ca_cd = C AND ca.end_date = '9999-12-31'
--LEFT JOIN EDW_PREPROD.cognos.att_lb lb ON lb.lb_cd = C.LOSS_BRKR_CD AND lb.end_date = '9999-12-31'
--LEFT JOIN EDW_PREPROD.cognos.att_ech ech ON ech.ech_cd = C.EMP_CLM_HNDLR_CD AND ech.end_date = '9999-12-31'
--UNION ALL 
    SELECT  CLM_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            CLM_NAME COLLATE DATABASE_DEFAULT AS be_name,
			CAST(CLM_CLSD_DT AS DATE) AS [CLAIM_CLOSED_DATE],
			CLM_MST_REF COLLATE DATABASE_DEFAULT AS [CLM_MSTR_REF],
			CAST(DT_LOSS_FROM AS DATE) AS [DT_LOSS_FROM],
			CAST(DT_LOSS_TO AS DATE) AS [DT_LOSS_TO],
			CAST(EVNT_DT AS DATE) AS [EVNT_DT],
			CAST(ADVSD_DT AS DATE) AS [ADVSD_DT],
			CAST(ATTACH_DT AS DATE) AS [ATTCH_DT],
			LOSS_BRKR_REF1 COLLATE DATABASE_DEFAULT AS [LOSS_BRKR_REF1],
			LOSS_BRKR_REF2 COLLATE DATABASE_DEFAULT AS [LOSS_BRKR_REF2],
			CAST(DT_LAST_MVMT AS DATE) AS [DT_LAST_MVMT],
			CAST(DT_LAST_SEEN AS DATE) AS [DT_LAST_SEEN],
			CAST(NEXT_REV_DT AS DATE) AS [NEXT_RVW_DT],
			CAST(DT_LAST_UPDT AS DATE) AS [DT_LAST_UPDT],
			ADVICE_TYPE_QUALIFIER COLLATE DATABASE_DEFAULT AS [ADVISE_TYPE_QUALIFIER],
			cs.be_id AS [CLM_STAT],
			ct.be_id AS [CLM_TYP],
			la.be_id AS [LOSS_AREA],
			lq.be_id AS [DT_LOSS_QUAL],
			mp.be_id AS [MSTR_PLCY_PAREN4],
			lc.be_id AS [LOSS_CAUSE],
			ob.be_id AS [ORIGIN_BRCH],
			sg.be_id AS [SBRGTN],
			dr.be_id AS [DNL_RSN],
			at.be_id AS [ACTN],
			io.be_id AS [INTGRTD_OCC],
			ng.be_id AS [NRTV_GRP],
			ch.be_id AS [CLM_HNDLR],
			la2.be_id AS [LOSS_ANAL2],
			la3.be_id AS [LOSS_ANAL3],
			la4.be_id AS [LOSS_ANAL4],
			lv1.be_id AS [LVL1_CAT],
			lv2.be_id AS [LVL2_CAT],
			lv3.be_id AS [LVL3_CAT],
			hb.be_id AS [HNDL_BRNCH],
			ul.be_id AS [ULU],
			CLMT.be_id AS [CLAIMANT],
			NULL AS [CA],
			lb.be_id AS [LB],
			ech.be_id AS [ECH],
			NULL AS [SEVERITY_CODE],
			c.source_key AS source_key
FROM EDW_Staging..STG_CLM_CBE_Claim_premium C
LEFT JOIN EDW_PREPROD.cognos.att_clm_stat cs ON C.CLM_STAT_CD = cs.clm_status_cd AND cs.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_clm_typ ct ON C.CLM_TYPE_CD = ct.clm_type_cd AND ct.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_loss_area la ON C.LOSS_AREA_CD = la.loss_area_cd AND la.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_dt_loss_qual lq ON C.DT_LOSS_QUAL_CD = lq.dt_loss_qual_cd AND lq.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_mstr_plcy mp ON mp.mstr_plcy_cd = C.MSTR_PLCY_CD AND c.source_key = mp.source_key
LEFT JOIN EDW_PREPROD.cognos.att_loss_cause lc ON lc.loss_cause_cd = C.LOSS_CAUSE_CD AND lc.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_origin_brch ob ON ob.origin_brch_cd = C.ORGN_BRANCH_CD AND ob.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_sbrgtn sg ON sg.sbrgtn_cd = C.SBRGTN_CD AND sg.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_dnl_rsn dr ON dr.dnl_rsn_cd= C.DNL_REASON_CD AND dr.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_actn at ON at.actn_cd = C.ACTN_CD AND at.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_intgrtd_occ io ON io.intgrtd_occ_cd = C.INTGRTD_OCC_CD AND io.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_nrtv_grp ng ON ng.nrtv_grp_cd = C.NRTV_GRP_CD AND ng.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_clm_hndlr ch ON ch.clm_hndlr_cd = C.CLM_HNDLR_CD AND ch.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_loss_anal2 la2 ON la2.loss_anal2_cd = C.LOSS_ANLYS2_CD AND la2.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_loss_anal3 la3 ON la3.loss_anal3_cd = C.LOSS_ANLYS3_CD AND la3.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_loss_anal4 la4 ON la4.loss_anal4_cd = C.LOSS_ANLYS4_CD AND la4.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_lvl1_cat lv1 ON lv1.lvl1_cat_cd = C.LVL1_CAT_CD AND lv1.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_lvl2_cat lv2 ON lv2.lvl2_cat_cd = C.LVL2_CAT_CD AND lv2.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_lvl3_cat lv3 ON lv3.lvl3_cat_cd = C.LVL3_CAT_CD AND lv3.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_hndl_brnch hb ON hb.hndl_brnch_cd = C.HNDL_BRANCH_CD AND hb.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_ULU ul ON ul.ULU_cd = C.USR_LAST_UPDT_CD AND ul.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_CLAIMANT CLMT ON CLMT.CLMT_CODE = C.CLMT_CD AND CLMT.end_date = '9999-12-31'
--LEFT JOIN EDW_PREPROD.cognos.att_ca ca ON ca.ca_cd = C AND ca.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_lb lb ON lb.lb_cd = C.LOSS_BRKR_CD AND lb.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_ech ech ON ech.ech_cd = C.EMP_CLM_HNDLR_CD AND ech.end_date = '9999-12-31'
/*UNION ALL 
    SELECT  CLM_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            CLM_NAME COLLATE DATABASE_DEFAULT AS be_name,
			CAST(CLM_CLSD_DT AS DATE) AS [CLAIM_CLOSED_DATE],
			CLM_MST_REF COLLATE DATABASE_DEFAULT AS [CLM_MSTR_REF],
			CAST(DT_LOSS_FROM AS DATE) AS [DT_LOSS_FROM],
			CAST(DT_LOSS_TO AS DATE) AS [DT_LOSS_TO],
			CAST(EVNT_DT AS DATE) AS [EVNT_DT],
			CAST(ADVSD_DT AS DATE) AS [ADVSD_DT],
			CAST(ATTACH_DT AS DATE) AS [ATTCH_DT],
			LOSS_BRKR_REF1 COLLATE DATABASE_DEFAULT AS [LOSS_BRKR_REF1],
			LOSS_BRKR_REF2 COLLATE DATABASE_DEFAULT AS [LOSS_BRKR_REF2],
			CAST(DT_LAST_MVMT AS DATE) AS [DT_LAST_MVMT],
			CAST(DT_LAST_SEEN AS DATE) AS [DT_LAST_SEEN],
			CAST(NEXT_REV_DT AS DATE) AS [NEXT_RVW_DT],
			CAST(DT_LAST_UPDT AS DATE) AS [DT_LAST_UPDT],
			ADVICE_TYPE_QUALIFIER COLLATE DATABASE_DEFAULT AS [ADVISE_TYPE_QUALIFIER],
			cs.be_id AS [CLM_STAT],
			ct.be_id AS [CLM_TYP],
			la.be_id AS [LOSS_AREA],
			lq.be_id AS [DT_LOSS_QUAL],
			mp.be_id AS [MSTR_PLCY_PAREN4],
			lc.be_id AS [LOSS_CAUSE],
			ob.be_id AS [ORIGIN_BRCH],
			sg.be_id AS [SBRGTN],
			dr.be_id AS [DNL_RSN],
			at.be_id AS [ACTN],
			io.be_id AS [INTGRTD_OCC],
			ng.be_id AS [NRTV_GRP],
			ch.be_id AS [CLM_HNDLR],
			la2.be_id AS [LOSS_ANAL2],
			la3.be_id AS [LOSS_ANAL3],
			la4.be_id AS [LOSS_ANAL4],
			lv1.be_id AS [LVL1_CAT],
			lv2.be_id AS [LVL2_CAT],
			lv3.be_id AS [LVL3_CAT],
			hb.be_id AS [HNDL_BRNCH],
			ul.be_id AS [ULU],
			CLMT.be_id AS [CLAIMANT],
			NULL AS [CA],
			lb.be_id AS [LB],
			ech.be_id AS [ECH],
			c.source_key
FROM EDW_Staging.FGEN.Claim C
LEFT JOIN EDW_PREPROD.cognos.att_clm_stat cs ON C.CLM_STAT_CD = cs.clm_status_cd AND cs.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_clm_typ ct ON C.CLM_TYPE_CD = ct.clm_type_cd AND ct.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_loss_area la ON C.LOSS_AREA_CD = la.loss_area_cd AND la.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_dt_loss_qual lq ON C.DT_LOSS_QUAL_CD = lq.dt_loss_qual_cd AND lq.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_mstr_plcy mp ON mp.mstr_plcy_cd = C.MSTR_PLCY_CD AND c.source_key = mp.source_key
LEFT JOIN EDW_PREPROD.cognos.att_loss_cause lc ON lc.loss_cause_cd = C.LOSS_CAUSE_CD AND lc.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_origin_brch ob ON ob.origin_brch_cd = C.ORGN_BRANCH_CD AND ob.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_sbrgtn sg ON sg.sbrgtn_cd = C.SBRGTN_CD AND sg.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_dnl_rsn dr ON dr.dnl_rsn_cd= C.DNL_REASON_CD AND dr.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_actn at ON at.actn_cd = C.ACTN_CD AND at.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_intgrtd_occ io ON io.intgrtd_occ_cd = C.INTGRTD_OCC_CD AND io.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_nrtv_grp ng ON ng.nrtv_grp_cd = C.NRTV_GRP_CD AND ng.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_clm_hndlr ch ON ch.clm_hndlr_cd = C.CLM_HNDLR_CD AND ch.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_loss_anal2 la2 ON la2.loss_anal2_cd = C.LOSS_ANLYS2_CD AND la2.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_loss_anal3 la3 ON la3.loss_anal3_cd = C.LOSS_ANLYS3_CD AND la3.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_loss_anal4 la4 ON la4.loss_anal4_cd = C.LOSS_ANLYS4_CD AND la4.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_lvl1_cat lv1 ON lv1.lvl1_cat_cd = C.LVL1_CAT_CD AND lv1.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_lvl2_cat lv2 ON lv2.lvl2_cat_cd = C.LVL2_CAT_CD AND lv2.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_lvl3_cat lv3 ON lv3.lvl3_cat_cd = C.LVL3_CAT_CD AND lv3.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_hndl_brnch hb ON hb.hndl_brnch_cd = C.HNDL_BRANCH_CD AND hb.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_ULU ul ON ul.ULU_cd = C.USR_LAST_UPDT_CD AND ul.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_CLAIMANT CLMT ON CLMT.CLMT_CODE = C.CLMT_CD AND CLMT.end_date = '9999-12-31'
--LEFT JOIN EDW_PREPROD.cognos.att_ca ca ON ca.ca_cd = C AND ca.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_lb lb ON lb.lb_cd = C.LOSS_BRKR_CD AND lb.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_ech ech ON ech.ech_cd = C.EMP_CLM_HNDLR_CD AND ech.end_date = '9999-12-31'*/

      

UNION ALL 
    SELECT  CLM_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            CLM_NAME COLLATE DATABASE_DEFAULT AS be_name,
			CAST(CLM_CLSD_DT AS DATE) AS [CLAIM_CLOSED_DATE],
			CLM_MST_REF COLLATE DATABASE_DEFAULT AS [CLM_MSTR_REF],
			CAST(DT_LOSS_FROM AS DATE) AS [DT_LOSS_FROM],
			CAST(DT_LOSS_TO AS DATE) AS [DT_LOSS_TO],
			CAST(EVNT_DT AS DATE) AS [EVNT_DT],
			CAST(ADVSD_DT AS DATE) AS [ADVSD_DT],
			CAST(ATTACH_DT AS DATE) AS [ATTCH_DT],
			LOSS_BRKR_REF1 COLLATE DATABASE_DEFAULT AS [LOSS_BRKR_REF1],
			LOSS_BRKR_REF2 COLLATE DATABASE_DEFAULT AS [LOSS_BRKR_REF2],
			CAST(DT_LAST_MVMT AS DATE) AS [DT_LAST_MVMT],
			CAST(DT_LAST_SEEN AS DATE) AS [DT_LAST_SEEN],
			CAST(NEXT_REV_DT AS DATE) AS [NEXT_RVW_DT],
			CAST(DT_LAST_UPDT AS DATE) AS [DT_LAST_UPDT],
			ADVICE_TYPE_QUALIFIER COLLATE DATABASE_DEFAULT AS [ADVISE_TYPE_QUALIFIER],
			cs.be_id AS [CLM_STAT],
			ct.be_id AS [CLM_TYP],
			la.be_id AS [LOSS_AREA],
			lq.be_id AS [DT_LOSS_QUAL],
			mp.be_id AS [MSTR_PLCY_PAREN4],
			lc.be_id AS [LOSS_CAUSE],
			ob.be_id AS [ORIGIN_BRCH],
			sg.be_id AS [SBRGTN],
			dr.be_id AS [DNL_RSN],
			at.be_id AS [ACTN],
			io.be_id AS [INTGRTD_OCC],
			ng.be_id AS [NRTV_GRP],
			ch.be_id AS [CLM_HNDLR],
			la2.be_id AS [LOSS_ANAL2],
			la3.be_id AS [LOSS_ANAL3],
			la4.be_id AS [LOSS_ANAL4],
			lv1.be_id AS [LVL1_CAT],
			lv2.be_id AS [LVL2_CAT],
			lv3.be_id AS [LVL3_CAT],
			hb.be_id AS [HNDL_BRNCH],
			ul.be_id AS [ULU],
			CLMT.be_id AS [CLAIMANT],
			NULL AS [CA],
			lb.be_id AS [LB],
			ech.be_id AS [ECH],
			NULL AS [SEVERITY_CODE],
			c.source_key
FROM EDW_Staging.websure.Claim C
LEFT JOIN EDW_PREPROD.cognos.att_clm_stat cs ON C.CLM_STAT_CD = cs.clm_status_cd AND cs.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_clm_typ ct ON C.CLM_TYPE_CD = ct.clm_type_cd AND ct.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_loss_area la ON C.LOSS_AREA_CD = la.loss_area_cd AND la.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_dt_loss_qual lq ON C.DT_LOSS_QUAL_CD = lq.dt_loss_qual_cd AND lq.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_mstr_plcy mp ON mp.mstr_plcy_cd = C.MSTR_PLCY_CD AND c.source_key = mp.source_key
LEFT JOIN EDW_PREPROD.cognos.att_loss_cause lc ON lc.loss_cause_cd = C.LOSS_CAUSE_CD AND lc.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_origin_brch ob ON ob.origin_brch_cd = C.ORGN_BRANCH_CD AND ob.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_sbrgtn sg ON sg.sbrgtn_cd = C.SBRGTN_CD AND sg.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_dnl_rsn dr ON dr.dnl_rsn_cd= C.DNL_REASON_CD AND dr.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_actn at ON at.actn_cd = C.ACTN_CD AND at.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_intgrtd_occ io ON io.intgrtd_occ_cd = C.INTGRTD_OCC_CD AND io.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_nrtv_grp ng ON ng.nrtv_grp_cd = C.NRTV_GRP_CD AND ng.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_clm_hndlr ch ON ch.clm_hndlr_cd = C.CLM_HNDLR_CD AND ch.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_loss_anal2 la2 ON la2.loss_anal2_cd = C.LOSS_ANLYS2_CD AND la2.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_loss_anal3 la3 ON la3.loss_anal3_cd = C.LOSS_ANLYS3_CD AND la3.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_loss_anal4 la4 ON la4.loss_anal4_cd = C.LOSS_ANLYS4_CD AND la4.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_lvl1_cat lv1 ON lv1.lvl1_cat_cd = C.LVL1_CAT_CD AND lv1.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_lvl2_cat lv2 ON lv2.lvl2_cat_cd = C.LVL2_CAT_CD AND lv2.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_lvl3_cat lv3 ON lv3.lvl3_cat_cd = C.LVL3_CAT_CD AND lv3.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_hndl_brnch hb ON hb.hndl_brnch_cd = C.HNDL_BRANCH_CD AND hb.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_ULU ul ON ul.ULU_cd = C.USR_LAST_UPDT_CD AND ul.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_CLAIMANT CLMT ON CLMT.CLMT_CODE = C.CLMT_CD AND CLMT.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_lb lb ON lb.lb_cd = C.LOSS_BRKR_CD AND lb.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_ech ech ON ech.ech_cd = C.EMP_CLM_HNDLR_CD AND ech.end_date = '9999-12-31'
      
	UNION ALL 
    SELECT  CLM_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            CLM_NAME COLLATE DATABASE_DEFAULT AS be_name,
			CAST(CLM_CLSD_DT AS DATE) AS [CLAIM_CLOSED_DATE],
			CLM_MST_REF COLLATE DATABASE_DEFAULT AS [CLM_MSTR_REF],
			CAST(DT_LOSS_FROM AS DATE) AS [DT_LOSS_FROM],
			CAST(DT_LOSS_TO AS DATE) AS [DT_LOSS_TO],
			CAST(EVNT_DT AS DATE) AS [EVNT_DT],
			CAST(ADVSD_DT AS DATE) AS [ADVSD_DT],
			CAST(ATTACH_DT AS DATE) AS [ATTCH_DT],
			LOSS_BRKR_REF1 COLLATE DATABASE_DEFAULT AS [LOSS_BRKR_REF1],
			LOSS_BRKR_REF2 COLLATE DATABASE_DEFAULT AS [LOSS_BRKR_REF2],
			CAST(DT_LAST_MVMT AS DATE) AS [DT_LAST_MVMT],
			CAST(DT_LAST_SEEN AS DATE) AS [DT_LAST_SEEN],
			CAST(NEXT_REV_DT AS DATE) AS [NEXT_RVW_DT],
			CAST(DT_LAST_UPDT AS DATE) AS [DT_LAST_UPDT],
			ADVICE_TYPE_QUALIFIER COLLATE DATABASE_DEFAULT AS [ADVISE_TYPE_QUALIFIER],
			cs.be_id AS [CLM_STAT],
			ct.be_id AS [CLM_TYP],
			la.be_id AS [LOSS_AREA],
			lq.be_id AS [DT_LOSS_QUAL],
			mp.be_id AS [MSTR_PLCY_PAREN4],
			lc.be_id AS [LOSS_CAUSE],
			ob.be_id AS [ORIGIN_BRCH],
			sg.be_id AS [SBRGTN],
			dr.be_id AS [DNL_RSN],
			at.be_id AS [ACTN],
			io.be_id AS [INTGRTD_OCC],
			ng.be_id AS [NRTV_GRP],
			ch.be_id AS [CLM_HNDLR],
			la2.be_id AS [LOSS_ANAL2],
			la3.be_id AS [LOSS_ANAL3],
			la4.be_id AS [LOSS_ANAL4],
			lv1.be_id AS [LVL1_CAT],
			lv2.be_id AS [LVL2_CAT],
			lv3.be_id AS [LVL3_CAT],
			hb.be_id AS [HNDL_BRNCH],
			ul.be_id AS [ULU],
			CLMT.be_id AS [CLAIMANT],
			NULL AS [CA],
			lb.be_id AS [LB],
			ech.be_id AS [ECH],
			NULL AS [SEVERITY_CODE],
			c.source_key AS source_key
FROM EDW_Staging.premium_hk.claim AS C
LEFT JOIN EDW_PREPROD.cognos.att_clm_stat cs ON C.CLM_STAT_CD = cs.clm_status_cd AND cs.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_clm_typ ct ON C.CLM_TYPE_CD = ct.clm_type_cd AND ct.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_loss_area la ON C.LOSS_AREA_CD = la.loss_area_cd AND la.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_dt_loss_qual lq ON C.DT_LOSS_QUAL_CD = lq.dt_loss_qual_cd AND lq.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_mstr_plcy mp ON mp.mstr_plcy_cd = C.MSTR_PLCY_CD COLLATE DATABASE_DEFAULT 
LEFT JOIN EDW_PREPROD.cognos.att_loss_cause lc ON lc.loss_cause_cd = C.LOSS_CAUSE_CD AND lc.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_origin_brch ob ON ob.origin_brch_cd = C.ORGN_BRANCH_CD AND ob.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_sbrgtn sg ON sg.sbrgtn_cd = C.SBRGTN_CD AND sg.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_dnl_rsn dr ON dr.dnl_rsn_cd= C.DNL_REASON_CD AND dr.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_actn at ON at.actn_cd = C.ACTN_CD AND at.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_intgrtd_occ io ON io.intgrtd_occ_cd = C.INTGRTD_OCC_CD AND io.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_nrtv_grp ng ON ng.nrtv_grp_cd = C.NRTV_GRP_CD AND ng.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_clm_hndlr ch ON ch.clm_hndlr_cd = C.CLM_HNDLR_CD AND ch.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_loss_anal2 la2 ON la2.loss_anal2_cd = C.LOSS_ANLYS2_CD AND la2.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_loss_anal3 la3 ON la3.loss_anal3_cd = C.LOSS_ANLYS3_CD AND la3.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_loss_anal4 la4 ON la4.loss_anal4_cd = C.LOSS_ANLYS4_CD AND la4.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_lvl1_cat lv1 ON lv1.lvl1_cat_cd = C.LVL1_CAT_CD AND lv1.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_lvl2_cat lv2 ON lv2.lvl2_cat_cd = C.LVL2_CAT_CD AND lv2.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_lvl3_cat lv3 ON lv3.lvl3_cat_cd = C.LVL3_CAT_CD AND lv3.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_hndl_brnch hb ON hb.hndl_brnch_cd = C.HNDL_BRANCH_CD AND hb.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_ULU ul ON ul.ULU_cd = C.USR_LAST_UPDT_CD AND ul.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_CLAIMANT CLMT ON CLMT.CLMT_CODE = C.CLMT_CD AND CLMT.end_date = '9999-12-31'
--LEFT JOIN EDW_PREPROD.cognos.att_ca ca ON ca.ca_cd = C AND ca.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_lb lb ON lb.lb_cd = C.LOSS_BRKR_CD AND lb.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_ech ech ON ech.ech_cd = C.EMP_CLM_HNDLR_CD AND ech.end_date = '9999-12-31'

   UNION ALL 
    SELECT  CLM_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            CLM_NAME COLLATE DATABASE_DEFAULT AS be_name,
			CAST(CLM_CLSD_DT AS DATE) AS [CLAIM_CLOSED_DATE],
			CLM_MST_REF COLLATE DATABASE_DEFAULT AS [CLM_MSTR_REF],
			CAST(DT_LOSS_FROM AS DATE) AS [DT_LOSS_FROM],
			CAST(DT_LOSS_TO AS DATE) AS [DT_LOSS_TO],
			CAST(EVNT_DT AS DATE) AS [EVNT_DT],
			CAST(ADVSD_DT AS DATE) AS [ADVSD_DT],
			CAST(ATTACH_DT AS DATE) AS [ATTCH_DT],
			LOSS_BRKR_REF1 COLLATE DATABASE_DEFAULT AS [LOSS_BRKR_REF1],
			LOSS_BRKR_REF2 COLLATE DATABASE_DEFAULT AS [LOSS_BRKR_REF2],
			CAST(DT_LAST_MVMT AS DATE) AS [DT_LAST_MVMT],
			CAST(DT_LAST_SEEN AS DATE) AS [DT_LAST_SEEN],
			CAST(NEXT_REV_DT AS DATE) AS [NEXT_RVW_DT],
			CAST(DT_LAST_UPDT AS DATE) AS [DT_LAST_UPDT],
			ADVICE_TYPE_QUALIFIER COLLATE DATABASE_DEFAULT AS [ADVISE_TYPE_QUALIFIER],
			cs.be_id AS [CLM_STAT],
			ct.be_id AS [CLM_TYP],
			la.be_id AS [LOSS_AREA],
			lq.be_id AS [DT_LOSS_QUAL],
			mp.be_id AS [MSTR_PLCY_PAREN4],
			lc.be_id AS [LOSS_CAUSE],
			ob.be_id AS [ORIGIN_BRCH],
			sg.be_id AS [SBRGTN],
			dr.be_id AS [DNL_RSN],
			at.be_id AS [ACTN],
			io.be_id AS [INTGRTD_OCC],
			ng.be_id AS [NRTV_GRP],
			ch.be_id AS [CLM_HNDLR],
			la2.be_id AS [LOSS_ANAL2],
			la3.be_id AS [LOSS_ANAL3],
			la4.be_id AS [LOSS_ANAL4],
			lv1.be_id AS [LVL1_CAT],
			lv2.be_id AS [LVL2_CAT],
			lv3.be_id AS [LVL3_CAT],
			hb.be_id AS [HNDL_BRNCH],
			ul.be_id AS [ULU],
			CLMT.be_id AS [CLAIMANT],
			NULL AS [CA],
			lb.be_id AS [LB],
			ech.be_id AS [ECH],
			NULL AS [SEVERITY_CODE],
			c.source_key AS source_key
FROM AW_STG.steadfast.claim AS C
LEFT JOIN EDW_PREPROD.cognos.att_clm_stat cs ON C.CLM_STAT_CD = cs.clm_status_cd AND cs.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_clm_typ ct ON C.CLM_TYPE_CD = ct.clm_type_cd AND ct.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_loss_area la ON C.LOSS_AREA_CD = la.loss_area_cd AND la.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_dt_loss_qual lq ON C.DT_LOSS_QUAL_CD = lq.dt_loss_qual_cd AND lq.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_mstr_plcy mp ON mp.mstr_plcy_cd = C.MSTR_PLCY_CD COLLATE DATABASE_DEFAULT 
LEFT JOIN EDW_PREPROD.cognos.att_loss_cause lc ON lc.loss_cause_cd = C.LOSS_CAUSE_CD AND lc.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_origin_brch ob ON ob.origin_brch_cd = C.ORGN_BRANCH_CD AND ob.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_sbrgtn sg ON sg.sbrgtn_cd = C.SBRGTN_CD AND sg.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_dnl_rsn dr ON dr.dnl_rsn_cd= C.DNL_REASON_CD AND dr.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_actn at ON at.actn_cd = C.ACTN_CD AND at.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_intgrtd_occ io ON io.intgrtd_occ_cd = C.INTGRTD_OCC_CD AND io.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_nrtv_grp ng ON ng.nrtv_grp_cd = C.NRTV_GRP_CD AND ng.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_clm_hndlr ch ON ch.clm_hndlr_cd = C.CLM_HNDLR_CD AND ch.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_loss_anal2 la2 ON la2.loss_anal2_cd = C.LOSS_ANLYS2_CD AND la2.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_loss_anal3 la3 ON la3.loss_anal3_cd = C.LOSS_ANLYS3_CD AND la3.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_loss_anal4 la4 ON la4.loss_anal4_cd = C.LOSS_ANLYS4_CD AND la4.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_lvl1_cat lv1 ON lv1.lvl1_cat_cd = C.LVL1_CAT_CD AND lv1.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_lvl2_cat lv2 ON lv2.lvl2_cat_cd = C.LVL2_CAT_CD AND lv2.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_lvl3_cat lv3 ON lv3.lvl3_cat_cd = C.LVL3_CAT_CD AND lv3.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_hndl_brnch hb ON hb.hndl_brnch_cd = C.HNDL_BRANCH_CD AND hb.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_ULU ul ON ul.ULU_cd = C.USR_LAST_UPDT_CD AND ul.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_CLAIMANT CLMT ON CLMT.CLMT_CODE = C.CLMT_CD AND CLMT.end_date = '9999-12-31'
--LEFT JOIN EDW_PREPROD.cognos.att_ca ca ON ca.ca_cd = C AND ca.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_lb lb ON lb.lb_cd = C.LOSS_BRKR_CD AND lb.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_ech ech ON ech.ech_cd = C.EMP_CLM_HNDLR_CD AND ech.end_date = '9999-12-31'

	UNION ALL 
    SELECT  CLM_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            CLM_NAME COLLATE DATABASE_DEFAULT AS be_name,
			CAST(CLM_CLSD_DT AS DATE) AS [CLAIM_CLOSED_DATE],
			CLM_MST_REF COLLATE DATABASE_DEFAULT AS [CLM_MSTR_REF],
			CAST(DT_LOSS_FROM AS DATE) AS [DT_LOSS_FROM],
			CAST(DT_LOSS_TO AS DATE) AS [DT_LOSS_TO],
			CAST(EVNT_DT AS DATE) AS [EVNT_DT],
			CAST(ADVSD_DT AS DATE) AS [ADVSD_DT],
			CAST(ATTACH_DT AS DATE) AS [ATTCH_DT],
			LOSS_BRKR_REF1 COLLATE DATABASE_DEFAULT AS [LOSS_BRKR_REF1],
			LOSS_BRKR_REF2 COLLATE DATABASE_DEFAULT AS [LOSS_BRKR_REF2],
			CAST(DT_LAST_MVMT AS DATE) AS [DT_LAST_MVMT],
			CAST(DT_LAST_SEEN AS DATE) AS [DT_LAST_SEEN],
			CAST(NEXT_REV_DT AS DATE) AS [NEXT_RVW_DT],
			CAST(DT_LAST_UPDT AS DATE) AS [DT_LAST_UPDT],
			ADVICE_TYPE_QUALIFIER COLLATE DATABASE_DEFAULT AS [ADVISE_TYPE_QUALIFIER],
			cs.be_id AS [CLM_STAT],
			ct.be_id AS [CLM_TYP],
			la.be_id AS [LOSS_AREA],
			lq.be_id AS [DT_LOSS_QUAL],
			mp.be_id AS [MSTR_PLCY_PAREN4],
			lc.be_id AS [LOSS_CAUSE],
			ob.be_id AS [ORIGIN_BRCH],
			sg.be_id AS [SBRGTN],
			dr.be_id AS [DNL_RSN],
			at.be_id AS [ACTN],
			io.be_id AS [INTGRTD_OCC],
			ng.be_id AS [NRTV_GRP],
			ch.be_id AS [CLM_HNDLR],
			la2.be_id AS [LOSS_ANAL2],
			la3.be_id AS [LOSS_ANAL3],
			la4.be_id AS [LOSS_ANAL4],
			lv1.be_id AS [LVL1_CAT],
			lv2.be_id AS [LVL2_CAT],
			lv3.be_id AS [LVL3_CAT],
			hb.be_id AS [HNDL_BRNCH],
			ul.be_id AS [ULU],
			CLMT.be_id AS [CLAIMANT],
			NULL AS [CA],
			lb.be_id AS [LB],
			ech.be_id AS [ECH],
			NULL AS [SEVERITY_CODE],
			c.source_key AS source_key
FROM EDW_Staging.premium_sg.claim AS C WITH(NOLOCK)
LEFT JOIN EDW_PREPROD.cognos.att_clm_stat cs ON C.CLM_STAT_CD = cs.clm_status_cd AND cs.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_clm_typ ct ON C.CLM_TYPE_CD = ct.clm_type_cd AND ct.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_loss_area la ON C.LOSS_AREA_CD = la.loss_area_cd AND la.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_dt_loss_qual lq ON C.DT_LOSS_QUAL_CD = lq.dt_loss_qual_cd AND lq.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_mstr_plcy mp ON mp.mstr_plcy_cd = C.MSTR_PLCY_CD COLLATE DATABASE_DEFAULT 
LEFT JOIN EDW_PREPROD.cognos.att_loss_cause lc ON lc.loss_cause_cd = C.LOSS_CAUSE_CD AND lc.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_origin_brch ob ON ob.origin_brch_cd = C.ORGN_BRANCH_CD AND ob.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_sbrgtn sg ON sg.sbrgtn_cd = C.SBRGTN_CD AND sg.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_dnl_rsn dr ON dr.dnl_rsn_cd= C.DNL_REASON_CD AND dr.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_actn at ON at.actn_cd = C.ACTN_CD AND at.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_intgrtd_occ io ON io.intgrtd_occ_cd = C.INTGRTD_OCC_CD AND io.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_nrtv_grp ng ON ng.nrtv_grp_cd = C.NRTV_GRP_CD AND ng.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_clm_hndlr ch ON ch.clm_hndlr_cd = C.CLM_HNDLR_CD AND ch.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_loss_anal2 la2 ON la2.loss_anal2_cd = C.LOSS_ANLYS2_CD AND la2.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_loss_anal3 la3 ON la3.loss_anal3_cd = C.LOSS_ANLYS3_CD AND la3.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_loss_anal4 la4 ON la4.loss_anal4_cd = C.LOSS_ANLYS4_CD AND la4.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_lvl1_cat lv1 ON lv1.lvl1_cat_cd = C.LVL1_CAT_CD AND lv1.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_lvl2_cat lv2 ON lv2.lvl2_cat_cd = C.LVL2_CAT_CD AND lv2.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_lvl3_cat lv3 ON lv3.lvl3_cat_cd = C.LVL3_CAT_CD AND lv3.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_hndl_brnch hb ON hb.hndl_brnch_cd = C.HNDL_BRANCH_CD AND hb.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_ULU ul ON ul.ULU_cd = C.USR_LAST_UPDT_CD AND ul.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_CLAIMANT CLMT ON CLMT.CLMT_CODE = C.CLMT_CD AND CLMT.end_date = '9999-12-31'
--LEFT JOIN EDW_PREPROD.cognos.att_ca ca ON ca.ca_cd = C AND ca.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_lb lb ON lb.lb_cd = C.LOSS_BRKR_CD AND lb.end_date = '9999-12-31'
LEFT JOIN EDW_PREPROD.cognos.att_ech ech ON ech.ech_cd = C.EMP_CLM_HNDLR_CD AND ech.end_date = '9999-12-31'

UNION ALL
-- Genius
	SELECT  CLM_CD COLLATE DATABASE_DEFAULT AS be_cd ,
				CLM_NAME COLLATE DATABASE_DEFAULT AS be_name,
				CAST(CLM_CLSD_DT AS DATE) AS [CLAIM_CLOSED_DATE],
				CLM_MST_REF COLLATE DATABASE_DEFAULT AS [CLM_MSTR_REF],
				CAST(DT_LOSS_FROM AS DATE) AS [DT_LOSS_FROM],
				CAST(DT_LOSS_TO AS DATE) AS [DT_LOSS_TO],
				CAST(EVNT_DT AS DATE) AS [EVNT_DT],
				CAST(ADVSD_DT AS DATE) AS [ADVSD_DT],
				CAST(ATTACH_DT AS DATE) AS [ATTCH_DT],
				LOSS_BRKR_REF1 COLLATE DATABASE_DEFAULT AS [LOSS_BRKR_REF1],
				LOSS_BRKR_REF2 COLLATE DATABASE_DEFAULT AS [LOSS_BRKR_REF2],
				CAST(DT_LAST_MVMT AS DATE) AS [DT_LAST_MVMT],
				CAST(DT_LAST_SEEN AS DATE) AS [DT_LAST_SEEN],
				CAST(NEXT_REV_DT AS DATE) AS [NEXT_RVW_DT],
				CAST(DT_LAST_UPDT AS DATE) AS [DT_LAST_UPDT],
				ADVICE_TYPE_QUALIFIER COLLATE DATABASE_DEFAULT AS [ADVISE_TYPE_QUALIFIER],
				cs.be_id AS [CLM_STAT],
				ct.be_id AS [CLM_TYP],
				la.be_id AS [LOSS_AREA],
				lq.be_id AS [DT_LOSS_QUAL],
				mp.be_id AS [MSTR_PLCY_PAREN4],
				lc.be_id AS [LOSS_CAUSE],
				ob.be_id AS [ORIGIN_BRCH],
				sg.be_id AS [SBRGTN],
				dr.be_id AS [DNL_RSN],
				at.be_id AS [ACTN],
				io.be_id AS [INTGRTD_OCC],
				ng.be_id AS [NRTV_GRP],
				ch.be_id AS [CLM_HNDLR],
				la2.be_id AS [LOSS_ANAL2],
				la3.be_id AS [LOSS_ANAL3],
				la4.be_id AS [LOSS_AN
