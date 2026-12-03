-- Database: AW_STG
-- Schema: dbo
-- Procedure: usp_stage_map_clm_openbox_level_1


CREATE PROCEDURE dbo.usp_stage_map_clm_openbox_level_1
AS
    SET NOCOUNT ON;
	
    DECLARE @vs_process_name VARCHAR(100),
        @vn_last_processed_event_id BIGINT,
        @vn_max_event_id BIGINT,
        @vdt_process_start_datetime DATETIME,
        @vdt_process_end_datetime DATETIME,
        @vn_rows_processed BIGINT,
        @vdt_data_datetime DATETIME,
        @vs_user_message VARCHAR(8000),
        @vn_error INT,
        @vn_error_severity INT,
        @vn_error_state INT,
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

BEGIN TRY 
	
BEGIN TRANSACTION; 

	DECLARE @LastDate AS CHAR(10) = '9999-12-31';

	TRUNCATE TABLE dbo.map_clm;

	INSERT INTO	dbo.map_clm	(
		claim_level,
		be_id,
		clm,
		CLM_SECT,
		START_DATE,
		END_DATE,
		CLM_TYP,
		CLM_STAT,
		DT_LOSS_QUAL,
		LVL1_CAT,
		LVL2_CAT,
		LVL3_CAT,
		HNDL_BRNCH,
		ORIGIN_BRCH,
		SBRGTN,
		DNL_RSN,
		ACTN,
		INTGRTD_OCC,
		LOSS_AREA,
		NRTV_GRP,
		LOSS_ANAL2,
		LOSS_ANAL3,
		LOSS_ANAL4,
		CLM_HNDLR,
		CLAIMANT,
		LOSS_CAUSE,
		source_key,
		CLM_TYP_NAME,
		CLM_TYPE_CD,
		CLM_STAT_NAME,
		CLM_STATUS_CD,
		DT_LOSS_QUAL_NAME,
		DT_LOSS_QUAL_CD,
		LOSS_CAUSE_NAME,
		LOSS_CAUSE_CD,
		ORIGIN_BRCH_NAME,
		ORIGIN_BRCH_CD,
		SBRGTN_NAME,
		SBRGTN_CD,
		DNL_RSN_NAME,
		DNL_RSN_CD,
		ACTN_NAME,
		ACTN_CD,
		INTGRTD_OCC_NAME,
		INTGRTD_OCC_CD,
		LOSS_AREA_NAME,
		LOSS_AREA_CD,
		NRTV_GRP_NAME,
		NRTV_GRP_CD,
		LOSS_ANAL2_NAME,
		LOSS_ANAL2_CD,
		LOSS_ANAL3_NAME,
		LOSS_ANAL3_CD,
		LOSS_ANAL4_NAME,
		LOSS_ANAL4_CD,
		LVL1_CAT_NAME,
		LVL1_CAT_CD,
		LVL1_CAT_QUAL,
		LVL2_CAT_NAME,
		LVL2_CAT_CD,
		LVL2_CAT_QUAL,
		LVL3_CAT_NAME,
		LVL3_CAT_CD,
		LVL3_CAT_QUAL,
		CLM_HNDLR_NAME,
		CLM_HNDLR_CD,
		CLAIMANT_NAME,
		CLMT_CODE,
		CLMT_LGL_NAME,
		CLMT_ADDR,
		CLMT_ADDR_LINE1,
		CLMT_ADDR_LINE2,
		CLMT_ADDR_LINE3,
		CLMT_ADDR_LINE4,
		CLMT_ADDR_LINE5,
		CLMT_D_AND_B,
		CLMT_DOM_RGN_CD,
		CLMT_DOM_REG_NM,
		CLMT_MKT_CAP,
		CLMT_DOM_CTRY_CD,
		CLMT_DOM_CTRY_NM,
		CLMT_DOM_ST_CD,
		CLMT_DOM_ST_NM,
		CLMT_PHONE_NBR,
		CLMT_ANN_REV,
		CLMT_FORTUNE_500,
		CLMT_ADDR_NM,
		CLMT_POST_CD,
		CLMT_NAIC,
		CLMT_FAX_NBR,
		CLMT_SIC_CD,
		HNDL_BRNCH_NAME,
		HNDL_BRNCH_CD,
		CLM_NAME,
		CLM_CD,
		DT_LAST_UPDT,
		NEXT_RVW_DT,
		ADVSD_DT,
		LOSS_BRKR_REF1,
		LOSS_BRKR_REF2,
		DT_LAST_MVMT,
		CLAIM_CLOSED_DATE,
		EVNT_DT,
		ATTCH_DT,
		CLM_MSTR_REF,
		DT_LOSS_FROM,
		DT_LOSS_TO,
		DT_LAST_SEEN,
		ADVISE_TYPE_QUALIFIER,
		MSTR_PLCY_PARENT,
		AUTH_BY,
		FRST_MVMT_LST_MVD,
		SCND_MVMT_LST_MVD,
		THRD_MVMT_LST_MVD,
		AUTH_BY_NAME,
		AUTHORIZED_BY_CODE,
		CLM_SECT_NAME,
		CLM_SECT_CD,
		MJR_PART_TYPE_CD,
		UA_LN_TYPE,
		PART_GRP_NBR,
		MJR_PART_TYPE,
		FRST_MVMT_LST_MVD_NAME,
		FRST_MVMT_LST_MVD_CD,
		SCND_MVMT_LST_MVD_NAME,
		SCND_MVMT_LST_MVD_CD,
		THRD_MVMT_LST_MVD_NAME,
		THRD_MVMT_LST_MVD_CD,
		CA,
		CA_NAME,
		CA_CD,
		CA_ADDR_LINE5,
		CA_POSTAL_CD,
		CA_ADDR_LINE3,
		CA_ADDR_LINE1,
		CA_ADDR_NM,
		CA_ADDR_LINE4,
		CA_DOM_CTRY_NM,
		CA_D_AND_B,
		CA_FAX_NBR,
		CA_PHONE_NBR,
		CA_ANN_REV,
		CA_MKT_CAP,
		CA_NAIC,
		CA_FORTUNE_500,
		CA_ADDR,
		CA_ADDR_LINE2,
		CA_DOM_ST_NM,
		CA_LGL_NM,
		CA_DOM_RGN_NM,
		CA_SIC_CD,
		CA_DOM_RGN_CD,
		CA_DOM_CTRY_CD,
		CA_DOM_ST_CD,
		ech,
		ech_name,
		ech_cd,
		ECH_FIRST_NM,
		ECH_LAST_NM,
		ULU,
		ulu_name,
		ulu_cd,
		ULU_FIRST_NM,
		ULU_LAST_NM,
		LB,
		LB_NAME,
		LB_CD,
		LB_DOM_RGN_NM,
		LB_DOM_RGN_CD,
		LB_PHONE_NBR,
		LB_DOM_CTRY_CD,
		LB_SIC_CD,
		LB_FORTUNE_500,
		LB_NAIC,
		LB_ANN_REV,
		LB_DOM_ST_CD,
		LB_POSTAL_CD,
		LB_LGL_NM,
		LB_ADDR_NM,
		LB_ADDR_LINE2,
		LB_ADDR_LINE1,
		LB_MKT_CAP,
		LB_ADDR_LINE4,
		LB_FAX_NBR,
		LB_ADDR,
		LB_DOM_CTRY_NM,
		LB_DOM_ST_NM,
		LB_ADDR_LINE3,
		LB_ADDR_LINE5,
		LB_D_AND_B,
		BE_START_DATE,
		BE_END_DATE,
		DOC_PATH,
		SEVERITY,
		SEVERE_REPORTABLE,
		INSURANCE_TYPE_DESC,
		INSURANCE_TYPE_CODE,
		CLAIM_CAUSE_GROUP_CODE,
		CLAIM_CAUSE_GROUP_DESC,
		MASTER_CLAIM_NUMBER,
		MASTERCLAIM,
		INCIDENT_DESC,
		LITIGATED,
		REPRESENTED,
		LITIGATION_TYPE_DESC,
		NATURE_OF_INJURY_DESC,
		NATURE_OF_INJURY_GROUP,
		NATURE_OF_ALLEGATION,
		NATURE_OF_ALLEGATION_GROU,
		FILE_TYPE,
		DATE_REPORTED_TO_DARWIN,
		CLAIM_MADE_DATE,
		INSURED_STATE,
		CLAIMANT_REOPENED_DATE
	)
	SELECT
		1								AS claim_level,
		a_clm.old_be_id 				AS be_id,
		a_clm.old_be_id					AS clm,
		c_sec.old_be_id					AS clm_sect,
		a_clm.start_date				AS START_DATE,
		@LastDate						AS END_DATE,
		c_typ.old_be_id					AS CLM_TYP,
		c_st.old_be_id					AS CLM_STAT,
		a_losq.old_be_id				AS DT_LOSS_QUAL,
		cat1.old_be_id					AS LVL1_CAT,
		cat2.old_be_id					AS LVL2_CAT,
		cat3.old_be_id					AS LVL3_CAT,
		a_hb.old_be_id					AS HNDL_BRNCH,
		or_b.old_be_id					AS ORIGIN_BRCH,
		a_sbrt.old_be_id				AS SBRGTN,
		a_dnl.old_be_id					AS DNL_RSN,
		act.old_be_id					AS ACTN,
		i_occ.old_be_id					AS INTGRTD_OCC,
		lar.old_be_id					AS LOSS_AREA,
		nrtv.old_be_id					AS NRTV_GRP,
		lan_2.old_be_id					AS LOSS_ANAL2,
		lan_3.old_be_id					AS LOSS_ANAL3,
		lan_4.old_be_id					AS LOSS_ANAL4,
		ch.old_be_id					AS CLM_HNDLR,
		cmt.old_be_id					AS CLAIMANT,
		lc.old_be_id					AS LOSS_CAUSE,
		c.source_key,
		c_typ.be_name					AS CLM_TYP_NAME,
		c_typ.clm_type_cd				AS CLM_TYPE_CD,
		c_st.be_name					AS CLM_STAT_NAME,
		c_st.clm_status_cd				AS CLM_STATUS_CD,
		a_losq.be_name					AS DT_LOSS_QUAL_NAME,
		a_losq.dt_loss_qual_cd			AS DT_LOSS_QUAL_CD,
		lc.be_name						AS LOSS_CAUSE_NAME,
		lc.loss_cause_cd				AS LOSS_CAUSE_CD,
		or_b.be_name					AS ORIGIN_BRCH_NAME,
		or_b.origin_brch_cd				AS ORIGIN_BRCH_CD,
		a_sbrt.be_name					AS SBRGTN_NAME,
		a_sbrt.sbrgtn_cd				AS SBRGTN_CD,
		a_dnl.be_name					AS DNL_RSN_NAME,
		a_dnl.dnl_rsn_cd				AS DNL_RSN_CD,
		act.be_name						AS ACTN_NAME,
		act.actn_cd						AS ACTN_CD,
		i_occ.be_name					AS INTGRTD_OCC_NAME,
		i_occ.intgrtd_occ_cd			AS INTGRTD_OCC_CD,
		COALESCE(c.LOSS_AREA_NAME, lar.be_name, 'Uncoded')						AS LOSS_AREA_NAME,
		lar.loss_area_cd				AS LOSS_AREA_CD,
		nrtv.be_name					AS NRTV_GRP_NAME,
		nrtv.nrtv_grp_cd				AS NRTV_GRP_CD,
		lan_2.be_name					AS LOSS_ANAL2_NAME,
		lan_2.loss_anal2_cd				AS LOSS_ANAL2_CD,
		lan_3.be_name					AS LOSS_ANAL3_NAME,
		lan_3.loss_anal3_cd				AS LOSS_ANAL3_CD,
		lan_4.be_name					AS LOSS_ANAL4_NAME,
		lan_4.loss_anal4_cd				AS LOSS_ANAL4_CD,
		cat1.be_name					AS LVL1_CAT_NAME,
		cat1.lvl1_cat_cd				AS LVL1_CAT_CD,
		'Uncoded'						AS LVL1_CAT_QUAL,
		cat2.be_name					AS LVL2_CAT_NAME,
		cat2.lvl2_cat_cd				AS LVL2_CAT_CD,
		'Uncoded'						AS LVL2_CAT_QUAL,
		cat3.be_name					AS LVL3_CAT_NAME,
		cat3.lvl3_cat_cd				AS LVL3_CAT_CD,
		'Uncoded'						AS LVL3_CAT_QUAL,
		c.CLM_HNDLR_NAME				AS CLM_HNDLR_NAME,
		ch.clm_hndlr_cd					AS CLM_HNDLR_CD,
		ISNULL(cmt.be_name, 'Uncoded')			AS CLAIMANT_NAME,
		ISNULL(cmt.CLMT_CODE, 'Uncoded')		AS CLMT_CODE,
		ISNULL(cmt.CLMT_LGL_NAME, 'Uncoded')	AS CLMT_LGL_NAME,
		ISNULL(cmt.CLMT_ADDR, 'Uncoded')		AS CLMT_ADDR,
		ISNULL(cmt.CLMT_ADDR_LINE1, 'Uncoded')	AS CLMT_ADDR_LINE1,
		ISNULL(cmt.CLMT_ADDR_LINE2, 'Uncoded')	AS CLMT_ADDR_LINE2,
		ISNULL(cmt.CLMT_ADDR_LINE3, 'Uncoded')	AS CLMT_ADDR_LINE3,
		ISNULL(cmt.CLMT_ADDR_LINE4, 'Uncoded')	AS CLMT_ADDR_LINE4,
		ISNULL(cmt.CLMT_ADDR_LINE5, 'Uncoded')	AS CLMT_ADDR_LINE5,
		ISNULL(cmt.CLMT_D_AND_B, 'Uncoded')		AS CLMT_D_AND_B,
		ISNULL(cmt.CLMT_DOM_RGN_CD, 'Uncoded')	AS CLMT_DOM_RGN_CD,
		ISNULL(cmt.CLMT_DOM_REG_NM, 'Uncoded')	AS CLMT_DOM_REG_NM,
		ISNULL(cmt.CLMT_MKT_CAP, 'Uncoded')		AS CLMT_MKT_CAP,
		ISNULL(cmt.CLMT_DOM_CTRY_CD, '-9999')	AS CLMT_DOM_CTRY_CD,
		ISNULL(cmt.CLMT_DOM_CTRY_NM, 'Uncoded')	AS CLMT_DOM_CTRY_NM,
		ISNULL(cmt.CLMT_DOM_ST_CD, '-9999')		AS CLMT_DOM_ST_CD,
		ISNULL(cmt.CLMT_DOM_ST_NM, 'Uncoded')	AS CLMT_DOM_ST_NM,
		ISNULL(cmt.CLMT_PHONE_NBR, 'Uncoded')	AS CLMT_PHONE_NBR,
		ISNULL(cmt.CLMT_ANN_REV, 'Uncoded')		AS CLMT_ANN_REV,
		ISNULL(cmt.CLMT_FORTUNE_500, 'Uncoded')	AS CLMT_FORTUNE_500,
		ISNULL(cmt.CLMT_ADDR_NM, 'Uncoded')		AS CLMT_ADDR_NM,
		ISNULL(cmt.CLMT_POST_CD, 'Uncoded')		AS CLMT_POST_CD,
		ISNULL(cmt.CLMT_NAIC, 'Uncoded')		AS CLMT_NAIC,
		ISNULL(cmt.CLMT_FAX_NBR, 'Uncoded')		AS CLMT_FAX_NBR,
		'-9999'							AS CLMT_SIC_CD,
		a_hb.be_name					AS HNDL_BRNCH_NAME,
		a_hb.hndl_brnch_cd				AS HNDL_BRNCH_CD,
		a_clm.be_name					AS CLM_NAME,
		c.CLM_cd						AS CLM_CD,
		c.DT_LAST_UPDT,
		a_clm.NEXT_RVW_DT,
		a_clm.ADVSD_DT,
		a_clm.LOSS_BRKR_REF1,
		a_clm.LOSS_BRKR_REF2,
		a_clm.DT_LAST_MVMT,
		a_clm.CLAIM_CLOSED_DATE,
		a_clm.EVNT_DT,
		a_clm.ATTCH_DT,
		a_clm.CLM_MSTR_REF,
		a_clm.DT_LOSS_FROM,
		a_clm.DT_LOSS_TO,
		a_clm.DT_LAST_SEEN,
		a_clm.ADVISE_TYPE_QUALIFIER,
		ISNULL(mp.old_BE_ID, '$NOOID')	AS MSTR_PLCY_PARENT,
		NULL							AS AUTH_BY,
		NULL							AS FRST_MVMT_LST_MVD,
		NULL							AS SCND_MVMT_LST_MVD,
		NULL							AS THRD_MVMT_LST_MVD,
		null							AS AUTH_BY_NAME,
		null							AS AUTHORIZED_BY_CODE,
		c_sec.be_name					AS CLM_SECT_NAME,
		c_sec.CLM_SECT_cd				AS CLM_SECT_CD,
		c_sec.MJR_PART_TYPE_CD			AS MJR_PART_TYPE_CD,
		NULL							AS UA_LN_TYPE,
		NULL							AS PART_GRP_NBR,
		c_sec.MJR_PART_TYPE				AS MJR_PART_TYPE,
		NULL							AS FRST_MVMT_LST_MVD_NAME,
		NULL							AS FRST_MVMT_LST_MVD_CD,
		NULL							AS SCND_MVMT_LST_MVD_NAME,
		NULL							AS SCND_MVMT_LST_MVD_CD,
		NULL							AS THRD_MVMT_LST_MVD_NAME,
		NULL							AS THRD_MVMT_LST_MVD_CD,
		ar.OLD_BE_ID					AS CA,
		ar.BE_NAME						AS CA_NAME,
		ar.ASSRD_CD						AS CA_CD,
		ar.ASSRD_ADDR_5					AS CA_ADDR_LINE5,
		ar.ASSRD_POSTAL_CD				AS CA_POSTAL_CD,
		ar.ASSRD_ADDR_3					AS CA_ADDR_LINE3,
		ar.ASSRD_ADDR_1					AS CA_ADDR_LINE1,
		ar.ASSRD_ADDR_NM				AS CA_ADDR_NM,
		ar.ASSRD_ADDR_4					AS CA_ADDR_LINE4,
		ar.ASSRD_CTRY					AS CA_DOM_CTRY_NM,
		ar.ASSRD_D_AND_B				AS CA_D_AND_B,
		ar.ASSRD_FAX_NBR				AS CA_FAX_NBR,
		ar.ASSRD_PHONE_NBR				AS CA_PHONE_NBR,
		ar.ASSRD_ANN_REV				AS CA_ANN_REV,
		ar.ASSRD_MKT_CAP				AS CA_MKT_CAP,
		ar.ASSRD_NAIC					AS CA_NAIC,
		ar.ASSRD_FORTUNE_500			AS CA_FORTUNE_500,
		ar.ASSRD_ADDR					AS CA_ADDR,
		ar.ASSRD_ADDR_2					AS CA_ADDR_LINE2,
		ar.ASSRD_ST						AS CA_DOM_ST_NM,
		ar.ASSRD_LEGAL_NM				AS CA_LGL_NM,
		ar.ASSRD_REG					AS CA_DOM_RGN_NM,
		'Uncoded'						AS CA_SIC_CD,
		'-9999'							AS CA_DOM_RGN_CD,
		'-9999'							AS CA_DOM_CTRY_CD,
		'-9999'							AS CA_DOM_ST_CD,
		ech.old_be_id					AS ech,
		ech.be_name						AS ech_name,
		ech.ech_cd,
		ech.ECH_FIRST_NM,
		ech.ECH_LAST_NM,
		ulu.old_be_id					AS ULU,
		ulu.be_name						AS ulu_name,
		ulu.ulu_cd,
		ulu.ULU_FIRST_NM,
		ulu.ULU_LAST_NM,
		lb.old_be_id					AS LB,
		lb.be_name						AS LB_NAME,
		lb.LB_CD,
		lb.LB_DOM_RGN_NM,
		lb.LB_DOM_RGN_CD,
		lb.LB_PHONE_NBR,
		lb.LB_DOM_CTRY_CD,
		lb.LB_SIC_CD,
		lb.LB_FORTUNE_500,
		lb.LB_NAIC,
		lb.LB_ANN_REV,
		lb.LB_DOM_ST_CD,
		lb.LB_POSTAL_CD,
		lb.LB_LGL_NM,
		lb.LB_ADDR_NM,
		lb.LB_ADDR_LINE2,
		lb.LB_ADDR_LINE1,
		lb.LB_MKT_CAP,
		lb.LB_ADDR_LINE4,
		lb.LB_FAX_NBR,
		lb.LB_ADDR,
		lb.LB_DOM_CTRY_NM,
		lb.LB_DOM_ST_NM,
		lb.LB_ADDR_LINE3,
		lb.LB_ADDR_LINE5,
		lb.LB_D_AND_B,
		'2008-01-01'					AS BE_START_DATE,
		@LastDate						AS BE_END_DATE,
		'Uncoded'						AS DOC_PATH,
		'-9999'							AS SEVERITY,
		NULL						AS SEVERE_REPORTABLE,  -- aw_stg.sbo.map_clm only allows 1 char in this field, all OB values are 'Uncoded' so making this NULL
		'Uncoded'						AS INSURANCE_TYPE_DESC,
		'-9999' 						AS INSURANCE_TYPE_CODE,
		'-9999'							AS CLAIM_CAUSE_GROUP_CODE,
		'Uncoded'						AS CLAIM_CAUSE_GROUP_DESC,
		'Uncoded'						AS MASTER_CLAIM_NUMBER,
		''								AS MASTERCLAIM,
		'Uncoded'						AS INCIDENT_DESC,
		''								AS LITIGATED,
		''								AS REPRESENTED,
		'Uncoded'						AS LITIGATION_TYPE_DESC,
		'Uncoded'						AS NATURE_OF_INJURY_DESC,
		'Uncoded'						AS NATURE_OF_INJURY_GROUP,
		'Uncoded'						AS NATURE_OF_ALLEGATION,
		'Uncoded'						AS NATURE_OF_ALLEGATION_GROU,
		'Uncoded'						AS FILE_TYPE,
		'9999-12-31'					AS DATE_REPORTED_TO_DARWIN,
		'9999-12-31'					AS CLAIM_MADE_DATE,
		'Uncoded'						AS INSURED_STATE,
		c.CLAIMANT_REOPENED_DATE

	FROM
					EDW_Staging.openbox.claim c
		LEFT JOIN	EDW_PREPROD.cognos.ATT_MSTR_PLCY	mp
			ON mp.MSTR_PLCY_CD		= c.MSTR_PLCY_CD 
			AND	mp.source_key		= c.source_key
		LEFT JOIN	EDW_PREPROD.cognos.att_CLM			a_clm
			ON a_clm.CLM_cd			= c.CLM_CD  
			AND a_clm.end_date		= @LastDate
		LEFT JOIN	EDW_PREPROD.cognos.att_clm_typ		c_typ
			ON c_typ.clm_type_cd	= c.CLM_TYPE_CD  
			AND c_typ.end_date		= @LastDate
		LEFT JOIN	EDW_PREPROD.cognos.att_clm_stat		c_st
			ON c.CLM_STAT_CD		= c_st.clm_status_cd
			AND c_st.end_date		= @LastDate
		LEFT JOIN	EDW_PREPROD.cognos.att_dt_loss_qual	a_losq
			ON c.DT_LOSS_QUAL_CD	= a_losq.dt_loss_qual_cd
			AND a_losq.end_date		= @LastDate
		LEFT JOIN	EDW_PREPROD.cognos.att_lvl1_cat		cat1
			ON c.LVL1_CAT_CD		= cat1.lvl1_cat_cd
			AND cat1.end_date		= @LastDate
		LEFT JOIN	EDW_PREPROD.cognos.att_lvl2_cat		cat2
			ON c.LVL2_CAT_CD		= cat2.lvl2_cat_cd
			AND cat2.end_date		= @LastDate
		LEFT JOIN	EDW_PREPROD.cognos.att_lvl3_cat		cat3
			ON c.LVL3_CAT_CD		= cat3.lvl3_cat_cd
			AND cat3.end_date		= @LastDate
		LEFT JOIN	EDW_PREPROD.cognos.att_hndl_brnch	a_hb
			ON c.HNDL_BRANCH_CD		= a_hb.hndl_brnch_cd
			AND a_hb.end_date		= @LastDate
		LEFT JOIN	EDW_PREPROD.cognos.att_origin_brch	or_b
			ON c.ORGN_BRANCH_CD		= or_b.origin_brch_cd
			AND or_b.end_date		= @LastDate
		LEFT JOIN	EDW_PREPROD.cognos.att_sbrgtn		a_sbrt
			ON c.SBRGTN_CD			= a_sbrt.sbrgtn_cd
			AND a_sbrt.end_date		= @LastDate
		LEFT JOIN	EDW_PREPROD.cognos.att_dnl_rsn		a_dnl
			ON c.DNL_REASON_CD		= a_dnl.dnl_rsn_cd
			AND a_dnl.end_date		= @LastDate
		LEFT JOIN	EDW_PREPROD.cognos.att_actn			act
			ON act.actn_cd			= c.ACTN_CD
			AND act.end_date		= @LastDate
		LEFT JOIN	EDW_PREPROD.cognos.att_intgrtd_occ	i_occ
			ON i_occ.intgrtd_occ_cd	= c.INTGRTD_OCC_CD
			AND i_occ.end_date		= @LastDate
		LEFT JOIN	EDW_PREPROD.cognos.ATT_LB			lb
			ON lb.lb_CD				= c.LOSS_BRKR_CD
			AND lb.end_date			= @LastDate
		LEFT JOIN	EDW_PREPROD.cognos.att_loss_area	lar
			ON lar.loss_area_cd		= c.LOSS_AREA_CD
			AND lar.end_date		= @LastDate
		LEFT JOIN	EDW_PREPROD.cognos.att_nrtv_grp		nrtv
			ON nrtv.nrtv_grp_cd		= c.NRTV_GRP_CD
			AND nrtv.end_date		= @LastDate
		LEFT JOIN	EDW_PREPROD.cognos.att_loss_anal2	lan_2
			ON lan_2.loss_anal2_cd	= c.LOSS_ANLYS2_CD
			AND lan_2.end_date		= @LastDate
		LEFT JOIN	EDW_PREPROD.cognos.att_loss_anal3	lan_3
			ON lan_3.loss_anal3_cd	= c.LOSS_ANLYS3_CD
			AND lan_3.end_date		= @LastDate
		LEFT JOIN	EDW_PREPROD.cognos.att_loss_anal4	lan_4
			ON lan_4.loss_anal4_cd	= c.LOSS_ANLYS4_CD
			AND lan_4.end_date		= @LastDate
		LEFT JOIN	EDW_PREPROD.cognos.att_clm_hndlr	ch
			ON ch.clm_hndlr_cd		= c.CLM_HNDLR_CD
			AND ch.end_date			= @LastDate
		LEFT JOIN	EDW_PREPROD.cognos.att_CLAIMANT		cmt
			ON cmt.CLMT_CODE		= c.CLMT_CD
			AND cmt.end_date		= @LastDate
		LEFT JOIN	EDW_PREPROD.cognos.ATT_ASSRD		ar
			ON ar.ASSRD_CD			= c.ASSRD_CD
			AND ar.end_date			= @LastDate
		LEFT JOIN	EDW_PREPROD.cognos.att_loss_cause	lc
			ON lc.loss_cause_cd		= c.LOSS_CAUSE_CD
			AND lc.end_date			= @LastDate
		LEFT JOIN	EDW_PREPROD.cognos.att_ech			ech
			ON ech.ech_cd			= c.EMP_CLM_HNDLR_CD
			AND ech.end_date		= @LastDate
		LEFT JOIN	EDW_PREPROD.cognos.att_ulu			ulu
			ON ulu.ulu_cd			= c.USR_LAST_UPDT_CD
			AND ulu.end_date		= @LastDate
		LEFT JOIN	EDW_PREPROD.cognos.att_CLM_SECT		c_sec
			ON c_sec.be_id			= 500000000
			AND c_sec.end_date		= @LastDate

/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG();
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
				      @vn_max_event_id);
				     
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
				   FROM     ETL.dbo.day
				   WHERE    today = 1
				 );    

		/*Update etl_controller:*/
		     
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        COMMIT TRANSACTION; 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;	



