
CREATE VIEW kalido.att_CLM_SECT
AS


 SELECT  SECT_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            SECT_NAME COLLATE DATABASE_DEFAULT AS be_name,
			UALN_TYP COLLATE DATABASE_DEFAULT AS UA_LN_TYPE,
			PART_GRP_NUM COLLATE DATABASE_DEFAULT AS PART_GRP_NBR,
			MJR_PART_TYP_CD COLLATE DATABASE_DEFAULT AS MJR_PART_TYPE_CD,
			MJR_PART_TYP COLLATE DATABASE_DEFAULT AS MJR_PART_TYPE,
			cl.be_id AS CLM,
			fm.be_id AS FRST_MVMT_LST_MVD,
			sm.be_id AS SCND_MVMT_LST_MVD,
			tm.be_id AS THRD_MVMT_LST_MVD,
			ab.be_id AS AUTH_BY
     ,cs.source_key
	FROM    edw_staging.genius.ClaimSection cs
	LEFT JOIN EDW_PREPROD.cognos.att_clm cl ON cl.CLM_cd = cs.CLM_CD AND cl.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_frst_mvmt_lst_mvd fm ON fm.frst_mvmt_lst_mvd_cd = cs.MVMT1_TYP1_LST_MVD_CD AND fm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_scnd_mvmt_lst_mvd sm ON sm.scnd_mvmt_lst_mvd_cd = cs.MVMT2_TYP1_LST_MVD_CD AND sm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_thrd_mvmt_lst_mvd tm ON tm.thrd_mvmt_lst_mvd_cd = cs.MVMT3_TYP1_LST_MVD_CD AND tm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_auth_by ab ON ab.authorized_by_code = cs.AUTH_BY_CD AND ab.end_date = '12-31-9999'
    UNION ALL 
    SELECT  SECT_CD AS be_cd ,
            SECT_NAME AS be_name,
			UALN_TYP AS UA_LN_TYPE,
			PART_GRP_NUM AS PART_GRP_NBR,
			MJR_PART_TYP_CD AS MJR_PART_TYPE_CD,
			MJR_PART_TYP AS MJR_PART_TYPE,
			cl.be_id AS CLM,
			fm.be_id AS FRST_MVMT_LST_MVD,
			sm.be_id AS SCND_MVMT_LST_MVD,
			tm.be_id AS THRD_MVMT_LST_MVD,
			ab.be_id AS AUTH_BY
     ,cs.source_key
	FROM    EDW_Staging..STG_CLM_CBE_ClaimsSection_premium cs
	LEFT JOIN EDW_PREPROD.cognos.att_clm cl ON cl.CLM_cd = cs.CLM_CD AND cl.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_frst_mvmt_lst_mvd fm ON fm.frst_mvmt_lst_mvd_cd = cs.MVMT1_TYP1_LST_MVD_CD AND fm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_scnd_mvmt_lst_mvd sm ON sm.scnd_mvmt_lst_mvd_cd = cs.MVMT2_TYP1_LST_MVD_CD AND sm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_thrd_mvmt_lst_mvd tm ON tm.thrd_mvmt_lst_mvd_cd = cs.MVMT3_TYP1_LST_MVD_CD AND tm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_auth_by ab ON ab.authorized_by_code = cs.AUTH_BY_CD AND ab.end_date = '12-31-9999'
    /*UNION ALL 
    SELECT  SECT_CD AS be_cd ,
            SECT_NAME AS be_name,
			UALN_TYP AS UA_LN_TYPE,
			PART_GRP_NUM AS PART_GRP_NBR,
			MJR_PART_TYP_CD AS MJR_PART_TYPE_CD,
			MJR_PART_TYP AS MJR_PART_TYPE,
			cl.be_id AS CLM,
			fm.be_id AS FRST_MVMT_LST_MVD,
			sm.be_id AS SCND_MVMT_LST_MVD,
			tm.be_id AS THRD_MVMT_LST_MVD,
			ab.be_id AS AUTH_BY
     ,cs.source_key
	FROM    EDW_Staging.FGEN.ClaimSection cs
	LEFT JOIN EDW_PREPROD.cognos.att_clm cl ON cl.CLM_cd = cs.CLM_CD AND cl.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_frst_mvmt_lst_mvd fm ON fm.frst_mvmt_lst_mvd_cd = cs.MVMT1_TYP1_LST_MVD_CD AND fm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_scnd_mvmt_lst_mvd sm ON sm.scnd_mvmt_lst_mvd_cd = cs.MVMT2_TYP1_LST_MVD_CD AND sm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_thrd_mvmt_lst_mvd tm ON tm.thrd_mvmt_lst_mvd_cd = cs.MVMT3_TYP1_LST_MVD_CD AND tm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_auth_by ab ON ab.authorized_by_code = cs.AUTH_BY_CD AND tm.end_date = '12-31-9999'*/
    UNION ALL 
    SELECT  SECT_CD AS be_cd ,
            SECT_NAME AS be_name,
			UALN_TYP AS UA_LN_TYPE,
			PART_GRP_NUM AS PART_GRP_NBR,
			MJR_PART_TYP_CD AS MJR_PART_TYPE_CD,
			MJR_PART_TYP AS MJR_PART_TYPE,
			cl.be_id AS CLM,
			fm.be_id AS FRST_MVMT_LST_MVD,
			sm.be_id AS SCND_MVMT_LST_MVD,
			tm.be_id AS THRD_MVMT_LST_MVD,
			ab.be_id AS AUTH_BY
     ,cs.source_key
	FROM    EDW_Staging.websure.ClaimSection cs
	LEFT JOIN EDW_PREPROD.cognos.att_clm cl ON cl.CLM_cd = cs.CLM_CD AND cl.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_frst_mvmt_lst_mvd fm ON fm.frst_mvmt_lst_mvd_cd = cs.MVMT1_TYP1_LST_MVD_CD AND fm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_scnd_mvmt_lst_mvd sm ON sm.scnd_mvmt_lst_mvd_cd = cs.MVMT2_TYP1_LST_MVD_CD AND sm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_thrd_mvmt_lst_mvd tm ON tm.thrd_mvmt_lst_mvd_cd = cs.MVMT3_TYP1_LST_MVD_CD AND tm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_auth_by ab ON ab.authorized_by_code = cs.AUTH_BY_CD AND ab.end_date = '12-31-9999'

	UNION ALL 
    SELECT  SECT_CD AS be_cd ,
            SECT_NAME AS be_name,
			UALN_TYP AS UA_LN_TYPE,
			PART_GRP_NUM AS PART_GRP_NBR,
			MJR_PART_TYP_CD AS MJR_PART_TYPE_CD,
			MJR_PART_TYP AS MJR_PART_TYPE,
			cl.be_id AS CLM,
			fm.be_id AS FRST_MVMT_LST_MVD,
			sm.be_id AS SCND_MVMT_LST_MVD,
			tm.be_id AS THRD_MVMT_LST_MVD,
			ab.be_id AS AUTH_BY
     ,cs.source_key
	FROM    EDW_Staging.premium_hk.claimsection AS cs
	LEFT JOIN EDW_PREPROD.cognos.att_clm cl ON cl.CLM_cd = cs.CLM_CD AND cl.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_frst_mvmt_lst_mvd fm ON fm.frst_mvmt_lst_mvd_cd = cs.MVMT1_TYP1_LST_MVD_CD AND fm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_scnd_mvmt_lst_mvd sm ON sm.scnd_mvmt_lst_mvd_cd = cs.MVMT2_TYP1_LST_MVD_CD AND sm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_thrd_mvmt_lst_mvd tm ON tm.thrd_mvmt_lst_mvd_cd = cs.MVMT3_TYP1_LST_MVD_CD AND tm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_auth_by ab ON ab.authorized_by_code = cs.AUTH_BY_CD AND ab.end_date = '12-31-9999'
    
	UNION ALL 
    SELECT  SECT_CD AS be_cd ,
            SECT_NAME AS be_name,
			UALN_TYP AS UA_LN_TYPE,
			PART_GRP_NUM AS PART_GRP_NBR,
			MJR_PART_TYP_CD AS MJR_PART_TYPE_CD,
			MJR_PART_TYP AS MJR_PART_TYPE,
			cl.be_id AS CLM,
			fm.be_id AS FRST_MVMT_LST_MVD,
			sm.be_id AS SCND_MVMT_LST_MVD,
			tm.be_id AS THRD_MVMT_LST_MVD,
			ab.be_id AS AUTH_BY
      ,cs.source_key
	FROM    AW_STG.steadfast.claimsection AS cs
	LEFT JOIN EDW_PREPROD.cognos.att_clm cl ON cl.CLM_cd = cs.CLM_CD AND cl.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_frst_mvmt_lst_mvd fm ON fm.frst_mvmt_lst_mvd_cd = cs.MVMT1_TYP1_LST_MVD_CD AND fm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_scnd_mvmt_lst_mvd sm ON sm.scnd_mvmt_lst_mvd_cd = cs.MVMT2_TYP1_LST_MVD_CD AND sm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_thrd_mvmt_lst_mvd tm ON tm.thrd_mvmt_lst_mvd_cd = cs.MVMT3_TYP1_LST_MVD_CD AND tm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_auth_by ab ON ab.authorized_by_code = cs.AUTH_BY_CD AND ab.end_date = '12-31-9999'

	UNION ALL 
    SELECT  SECT_CD AS be_cd ,
            SECT_NAME AS be_name,
			UALN_TYP AS UA_LN_TYPE,
			PART_GRP_NUM AS PART_GRP_NBR,
			MJR_PART_TYP_CD AS MJR_PART_TYPE_CD,
			MJR_PART_TYP AS MJR_PART_TYPE,
			cl.be_id AS CLM,
			fm.be_id AS FRST_MVMT_LST_MVD,
			sm.be_id AS SCND_MVMT_LST_MVD,
			tm.be_id AS THRD_MVMT_LST_MVD,
			ab.be_id AS AUTH_BY
      ,cs.source_key
	FROM    EDW_Staging.premium_sg.claimsection AS cs
	LEFT JOIN EDW_PREPROD.cognos.att_clm cl ON cl.CLM_cd = cs.CLM_CD AND cl.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_frst_mvmt_lst_mvd fm ON fm.frst_mvmt_lst_mvd_cd = cs.MVMT1_TYP1_LST_MVD_CD AND fm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_scnd_mvmt_lst_mvd sm ON sm.scnd_mvmt_lst_mvd_cd = cs.MVMT2_TYP1_LST_MVD_CD AND sm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_thrd_mvmt_lst_mvd tm ON tm.thrd_mvmt_lst_mvd_cd = cs.MVMT3_TYP1_LST_MVD_CD AND tm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_auth_by ab ON ab.authorized_by_code = cs.AUTH_BY_CD AND ab.end_date = '12-31-9999'
	UNION ALL 
    SELECT  SECT_CD AS be_cd ,
            SECT_NAME AS be_name,
			UALN_TYP AS UA_LN_TYPE,
			PART_GRP_NUM AS PART_GRP_NBR,
			MJR_PART_TYP_CD AS MJR_PART_TYPE_CD,
			MJR_PART_TYP AS MJR_PART_TYPE,
			cl.be_id AS CLM,
			fm.be_id AS FRST_MVMT_LST_MVD,
			sm.be_id AS SCND_MVMT_LST_MVD,
			tm.be_id AS THRD_MVMT_LST_MVD,
			ab.be_id AS AUTH_BY
      ,cs.source_key
	FROM    EDW_Staging.Dragon.ClaimSection cs
	LEFT JOIN EDW_PREPROD.cognos.att_clm cl ON cl.CLM_cd = cs.CLM_CD AND cl.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_frst_mvmt_lst_mvd fm ON fm.frst_mvmt_lst_mvd_cd = cs.MVMT1_TYP1_LST_MVD_CD AND fm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_scnd_mvmt_lst_mvd sm ON sm.scnd_mvmt_lst_mvd_cd = cs.MVMT2_TYP1_LST_MVD_CD AND sm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_thrd_mvmt_lst_mvd tm ON tm.thrd_mvmt_lst_mvd_cd = cs.MVMT3_TYP1_LST_MVD_CD AND tm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_auth_by ab ON ab.authorized_by_code = cs.AUTH_BY_CD AND ab.end_date = '12-31-9999'
	UNION ALL 
    SELECT  SECT_CD AS be_cd ,
            SECT_NAME AS be_name,
			UALN_TYP AS UA_LN_TYPE,
			PART_GRP_NUM AS PART_GRP_NBR,
			MJR_PART_TYP_CD AS MJR_PART_TYPE_CD,
			MJR_PART_TYP AS MJR_PART_TYPE,
			cl.be_id AS CLM,
			fm.be_id AS FRST_MVMT_LST_MVD,
			sm.be_id AS SCND_MVMT_LST_MVD,
			tm.be_id AS THRD_MVMT_LST_MVD,
			ab.be_id AS AUTH_BY,
			cs.source_key
	FROM    EDW_Staging.ebao.ClaimSection AS cs
	LEFT JOIN EDW_PREPROD.cognos.att_clm cl ON cl.CLM_cd = cs.CLM_CD AND cl.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_frst_mvmt_lst_mvd fm ON fm.frst_mvmt_lst_mvd_cd = cs.MVMT1_TYP1_LST_MVD_CD AND fm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_scnd_mvmt_lst_mvd sm ON sm.scnd_mvmt_lst_mvd_cd = cs.MVMT2_TYP1_LST_MVD_CD AND sm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_thrd_mvmt_lst_mvd tm ON tm.thrd_mvmt_lst_mvd_cd = cs.MVMT3_TYP1_LST_MVD_CD AND tm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_auth_by ab ON ab.authorized_by_code = cs.AUTH_BY_CD AND ab.end_date = '12-31-9999'

UNION ALL

	SELECT
		SECT_CD			COLLATE DATABASE_DEFAULT	AS be_cd,
		SECT_NAME		COLLATE DATABASE_DEFAULT	AS be_name,
		UALN_TYP		COLLATE DATABASE_DEFAULT	AS UA_LN_TYPE,
		PART_GRP_NUM	COLLATE DATABASE_DEFAULT	AS PART_GRP_NBR,
		MJR_PART_TYP_CD	COLLATE DATABASE_DEFAULT	AS MJR_PART_TYPE_CD,
		MJR_PART_TYP	COLLATE DATABASE_DEFAULT	AS MJR_PART_TYPE,
		cl.be_id									AS CLM,
		fm.be_id									AS FRST_MVMT_LST_MVD,
		sm.be_id									AS SCND_MVMT_LST_MVD,
		tm.be_id									AS THRD_MVMT_LST_MVD,
		ab.be_id									AS AUTH_BY,
		cs.source_key
	FROM
					EDW_Staging.openbox.ClaimSection			AS cs
		LEFT JOIN	EDW_PREPROD.cognos.att_clm					AS cl	ON cl.CLM_cd				= cs.CLM_CD					AND cl.end_date = '12-31-9999'
		LEFT JOIN	EDW_PREPROD.cognos.att_frst_mvmt_lst_mvd	AS fm	ON fm.frst_mvmt_lst_mvd_cd	= cs.MVMT1_TYP1_LST_MVD_CD	AND fm.end_date = '12-31-9999'
		LEFT JOIN	EDW_PREPROD.cognos.att_scnd_mvmt_lst_mvd	AS sm	ON sm.scnd_mvmt_lst_mvd_cd	= cs.MVMT2_TYP1_LST_MVD_CD	AND sm.end_date = '12-31-9999'
		LEFT JOIN	EDW_PREPROD.cognos.att_thrd_mvmt_lst_mvd	AS tm	ON tm.thrd_mvmt_lst_mvd_cd	= cs.MVMT3_TYP1_LST_MVD_CD	AND tm.end_date = '12-31-9999'
		LEFT JOIN	EDW_PREPROD.cognos.att_auth_by				AS ab	ON ab.authorized_by_code	= cs.AUTH_BY_CD				AND ab.end_date = '12-31-9999'

    UNION ALL 
    SELECT  SECT_CD AS be_cd ,
            SECT_NAME AS be_name,
			UALN_TYP AS UA_LN_TYPE,
			PART_GRP_NUM AS PART_GRP_NBR,
			MJR_PART_TYP_CD AS MJR_PART_TYPE_CD,
			MJR_PART_TYP AS MJR_PART_TYPE,
			cl.be_id AS CLM,
			fm.be_id AS FRST_MVMT_LST_MVD,
			sm.be_id AS SCND_MVMT_LST_MVD,
			tm.be_id AS THRD_MVMT_LST_MVD,
			ab.be_id AS AUTH_BY
     ,cs.source_key
	FROM    EDW_Staging.premium_au.claimsection cs
	LEFT JOIN EDW_PREPROD.cognos.att_clm cl ON cl.CLM_cd = cs.CLM_CD AND cl.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_frst_mvmt_lst_mvd fm ON fm.frst_mvmt_lst_mvd_cd = cs.MVMT1_TYP1_LST_MVD_CD AND fm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_scnd_mvmt_lst_mvd sm ON sm.scnd_mvmt_lst_mvd_cd = cs.MVMT2_TYP1_LST_MVD_CD AND sm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_thrd_mvmt_lst_mvd tm ON tm.thrd_mvmt_lst_mvd_cd = cs.MVMT3_TYP1_LST_MVD_CD AND tm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_auth_by ab ON ab.authorized_by_code = cs.AUTH_BY_CD AND ab.end_date = '12-31-9999'

	UNION ALL 
    SELECT  SECT_CD AS be_cd ,
            SECT_NAME AS be_name,
			UALN_TYP AS UA_LN_TYPE,
			PART_GRP_NUM AS PART_GRP_NBR,
			MJR_PART_TYP_CD AS MJR_PART_TYPE_CD,
			MJR_PART_TYP AS MJR_PART_TYPE,
			cl.be_id AS CLM,
			fm.be_id AS FRST_MVMT_LST_MVD,
			sm.be_id AS SCND_MVMT_LST_MVD,
			tm.be_id AS THRD_MVMT_LST_MVD,
			ab.be_id AS AUTH_BY,
			cs.source_key
	FROM    EDW_Staging.ebao_na.ClaimSection AS cs
	LEFT JOIN EDW_PREPROD.cognos.att_clm cl ON cl.CLM_cd = cs.CLM_CD AND cl.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_frst_mvmt_lst_mvd fm ON fm.frst_mvmt_lst_mvd_cd = cs.MVMT1_TYP1_LST_MVD_CD AND fm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_scnd_mvmt_lst_mvd sm ON sm.scnd_mvmt_lst_mvd_cd = cs.MVMT2_TYP1_LST_MVD_CD AND sm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_thrd_mvmt_lst_mvd tm ON tm.thrd_mvmt_lst_mvd_cd = cs.MVMT3_TYP1_LST_MVD_CD AND tm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_auth_by ab ON ab.authorized_by_code = cs.AUTH_BY_CD AND ab.end_date = '12-31-9999'
	
	UNION ALL 
    SELECT  SECT_CD AS be_cd ,
            SECT_NAME AS be_name,
			UALN_TYP AS UA_LN_TYPE,
			PART_GRP_NUM AS PART_GRP_NBR,
			MJR_PART_TYP_CD AS MJR_PART_TYPE_CD,
			MJR_PART_TYP AS MJR_PART_TYPE,
			cl.be_id AS CLM,
			fm.be_id AS FRST_MVMT_LST_MVD,
			sm.be_id AS SCND_MVMT_LST_MVD,
			tm.be_id AS THRD_MVMT_LST_MVD,
			ab.be_id AS AUTH_BY,
			cs.source_key
	FROM    EDW_Staging.ebao_emeac.ClaimSection AS cs
	LEFT JOIN EDW_PREPROD.cognos.att_clm cl ON cl.CLM_cd = cs.CLM_CD AND cl.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_frst_mvmt_lst_mvd fm ON fm.frst_mvmt_lst_mvd_cd = cs.MVMT1_TYP1_LST_MVD_CD AND fm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_scnd_mvmt_lst_mvd sm ON sm.scnd_mvmt_lst_mvd_cd = cs.MVMT2_TYP1_LST_MVD_CD AND sm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_thrd_mvmt_lst_mvd tm ON tm.thrd_mvmt_lst_mvd_cd = cs.MVMT3_TYP1_LST_MVD_CD AND tm.end_date = '12-31-9999'
	LEFT JOIN EDW_PREPROD.cognos.att_auth_by ab ON ab.authorized_by_code = cs.AUTH_BY_CD AND ab.end_date = '12-31-9999'


