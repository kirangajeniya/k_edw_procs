
CREATE VIEW cognos.stage_att_CLM
AS
SELECT ISNULL(be_id, ROW_NUMBER() OVER (ORDER BY row_key)) AS be_id,
    be_cd,
    be_name,
    CLAIM_CLOSED_DATE,
    CLM_MSTR_REF,
    DT_LOSS_FROM,
    DT_LOSS_TO,
    EVNT_DT,
    ADVSD_DT,
    ATTCH_DT,
    LOSS_BRKR_REF1,
    LOSS_BRKR_REF2,
    DT_LAST_MVMT,
    DT_LAST_SEEN,
    NEXT_RVW_DT,
    DT_LAST_UPDT,
    ADVISE_TYPE_QUALIFIER,
    CLM_STAT,
    CLM_TYP,
    LOSS_AREA,
    DT_LOSS_QUAL,
    MSTR_PLCY_PAREN4,
    LOSS_CAUSE,
    ORIGIN_BRCH,
    SBRGTN,
    DNL_RSN,
    ACTN,
    INTGRTD_OCC,
    NRTV_GRP,
    CLM_HNDLR,
    LOSS_ANAL2,
    LOSS_ANAL3,
    LOSS_ANAL4,
    LVL1_CAT,
    LVL2_CAT,
    LVL3_CAT,
    HNDL_BRNCH,
    ULU,
    CLAIMANT,
    CA,
    LB,
    ECH,
	SEVERITY_CODE,
    LOWER(CONVERT(VARCHAR(32),HASHBYTES(
                                                           'SHA1',
                                                           (be_name
                                                            + CAST(ISNULL(CLAIM_CLOSED_DATE, '1900-01-01') AS VARCHAR(255))
                                                            + CAST(ISNULL(CLM_MSTR_REF, 0) AS VARCHAR(255))
                                                            + CAST(ISNULL(DT_LOSS_FROM, '1900-01-01') AS VARCHAR(255))
                                                            + CAST(ISNULL(DT_LOSS_TO, '1900-01-01') AS VARCHAR(255))
                                                            + CAST(ISNULL(EVNT_DT, '1900-01-01') AS VARCHAR(255))
                                                            + CAST(ISNULL(ADVSD_DT, '1900-01-01') AS VARCHAR(255))
                                                            + CAST(ISNULL(ATTCH_DT, '1900-01-01') AS VARCHAR(255))
                                                            + CAST(ISNULL(LOSS_BRKR_REF1, 0) AS VARCHAR(255))
                                                            + CAST(ISNULL(LOSS_BRKR_REF2, 0) AS VARCHAR(255))
                                                            + CAST(ISNULL(DT_LAST_MVMT, '1900-01-01') AS VARCHAR(255))
                                                            + CAST(ISNULL(DT_LAST_SEEN, '1900-01-01') AS VARCHAR(255))
                                                            + CAST(ISNULL(NEXT_RVW_DT, '1900-01-01') AS VARCHAR(255))
                                                            + CAST(ISNULL(DT_LAST_UPDT, '1900-01-01') AS VARCHAR(255))
                                                            + CAST(ISNULL(ADVISE_TYPE_QUALIFIER, 0) AS VARCHAR(255))
                                                            + CAST(ISNULL(CLM_STAT, 0) AS VARCHAR(255))
                                                            + CAST(ISNULL(CLM_TYP, 0) AS VARCHAR(255))
                                                            + CAST(ISNULL(LOSS_AREA, 0) AS VARCHAR(255))
                                                            + CAST(ISNULL(DT_LOSS_QUAL, 0) AS VARCHAR(255))
                                                            + CAST(ISNULL(MSTR_PLCY_PAREN4, 0) AS VARCHAR(255))
                                                            + CAST(ISNULL(LOSS_CAUSE, 0) AS VARCHAR(255))
                                                            + CAST(ISNULL(ORIGIN_BRCH, 0) AS VARCHAR(255))
                                                            + CAST(ISNULL(SBRGTN, 0) AS VARCHAR(255))
                                                            + CAST(ISNULL(DNL_RSN, 0) AS VARCHAR(255))
                                                            + CAST(ISNULL(ACTN, 0) AS VARCHAR(255))
                                                            + CAST(ISNULL(INTGRTD_OCC, 0) AS VARCHAR(255))
                                                            + CAST(ISNULL(NRTV_GRP, 0) AS VARCHAR(255))
                                                            + CAST(ISNULL(CLM_HNDLR, 0) AS VARCHAR(255))
                                                            + CAST(ISNULL(LOSS_ANAL2, 0) AS VARCHAR(255))
                                                            + CAST(ISNULL(LOSS_ANAL3, 0) AS VARCHAR(255))
                                                            + CAST(ISNULL(LOSS_ANAL4, 0) AS VARCHAR(255))
                                                            + CAST(ISNULL(LVL1_CAT, 0) AS VARCHAR(255))
                                                            + CAST(ISNULL(LVL2_CAT, 0) AS VARCHAR(255))
                                                            + CAST(ISNULL(LVL3_CAT, 0) AS VARCHAR(255))
                                                            + CAST(ISNULL(HNDL_BRNCH, 0) AS VARCHAR(255))
                                                            + CAST(ISNULL(ULU, 0) AS VARCHAR(255))
                                                            + CAST(ISNULL(CLAIMANT, 0) AS VARCHAR(255))
                                                            + CAST(ISNULL(CA, 0) AS VARCHAR(255))
                                                            + CAST(ISNULL(LB, 0) AS VARCHAR(255))
                                                            + CAST(ISNULL(ECH, 0) AS VARCHAR(255))
                                                            + CAST(ISNULL(SEVERITY_CODE, 0) AS VARCHAR(255))
                                                           )
                                                       ), 2)) AS hash_value,
    source_key
FROM
(
    SELECT DISTINCT
        tt.be_id AS be_id,
        tt.clm_cd AS row_key,
        CAST(s.be_cd AS VARCHAR(50)) AS be_cd,
        CAST(s.be_name AS VARCHAR(255)) AS be_name,
        s.CLAIM_CLOSED_DATE,
        s.CLM_MSTR_REF,
        s.DT_LOSS_FROM,
        s.DT_LOSS_TO,
        s.EVNT_DT,
        s.ADVSD_DT,
        s.ATTCH_DT,
        s.LOSS_BRKR_REF1,
        s.LOSS_BRKR_REF2,
        s.DT_LAST_MVMT,
        s.DT_LAST_SEEN,
        s.NEXT_RVW_DT,
        s.DT_LAST_UPDT,
        s.ADVISE_TYPE_QUALIFIER,
        s.CLM_STAT,
        s.CLM_TYP,
        s.LOSS_AREA,
        s.DT_LOSS_QUAL,
        s.MSTR_PLCY_PAREN4,
        s.LOSS_CAUSE,
        s.ORIGIN_BRCH,
        s.SBRGTN,
        s.DNL_RSN,
        s.ACTN,
        s.INTGRTD_OCC,
        s.NRTV_GRP,
        s.CLM_HNDLR,
        s.LOSS_ANAL2,
        s.LOSS_ANAL3,
        s.LOSS_ANAL4,
        s.LVL1_CAT,
        s.LVL2_CAT,
        s.LVL3_CAT,
        s.HNDL_BRNCH,
        s.ULU,
        s.CLAIMANT,
        s.CA,
        s.LB,
        s.ECH,
		s.SEVERITY_CODE,
        s.source_key
    FROM AW_STG.kalido.att_CLM s
        LEFT JOIN EDW_PREPROD.cognos.att_CLM tt
            ON s.be_cd = tt.clm_cd
               AND tt.end_date = '9999-12-31'
               AND tt.source_key = s.source_key
) source_data;


