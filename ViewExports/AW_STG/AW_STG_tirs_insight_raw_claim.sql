
CREATE  VIEW tirs_insight.[raw_claim]
AS

/**********************************************************************************
**		Name:	tirs_insight.raw_claim
**		Desc:	Used as the source for the tirs claim etl.
**
**		Date:			Author:			Description:
**		----------		-----------		--------------------------------------
**		05/22/2012		Jeff Devine		Initial version 
**
**		
**********************************************************************************/

SELECT 
    clm_key,
    trty_key,
    section_key,
    insured,
    status_flg,
    claim_type_cd,
    claimant,
    examiner,
    ced_clm_ref,
    lob_key,
    brkr_clm_ref,
    clm_policy_cd,
    loss_dt,
    nature_cd,
    injury_cd,
    rpt_dt,
    alae_cd,
    loc,
    city_nm,
    zip_cd,
    country_cd,
    county_cd,
    liab_assess_cd,
    gross_settl_amt,
    ced_settl_amt,
    plaintiff_age,
    claim_no_old,
    rpt_ofc_cd,
    payee_br_key,
    create_dt,
    touch_dt,
    ced_close_dt,
    source_key
FROM 
    AW_SRC.tirs_insight.claim
    CROSS JOIN (SELECT source_key FROM INSIGHT.dbo.sources WHERE source_name = 'tirs') AS s


