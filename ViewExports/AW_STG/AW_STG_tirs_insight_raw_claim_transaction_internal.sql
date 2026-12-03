
CREATE  VIEW tirs_insight.[raw_claim_transaction_internal]
AS

/**********************************************************************************
**		Name:	tirs_insight.raw_claim_transaction_internal
**		Desc:	Used as the source for the tirs claim transaction etl.
**
**		Date:			Author:			Description:
**		----------		-----------		--------------------------------------
**		07/02/2012		Jeff Devine		Initial version
**      07/26/2012      Jeff Devine     Changed object name
**
**		
**********************************************************************************/

SELECT
    t.trans_key,
    t.clm_key,
    t.acct_yr,
    t.entry_dt,
    t.reg_dt,
    t.trans_cd,
    t.rpt_ofc_cd,
    t.curr_cd,
    t.settl_curr_cd,    
    t.settl_amt,
    t.indmnty_amt,
    t.xpns_amt, -- EXPNS_AMT,
    t.trc_xpns, -- AWAC_EXPNS,
    t.reinstmt_amt, -- RINST_PREM,
    t.brokerage, -- BRKRG,
    t.tax_on_prem, -- TAX,
    t.indmnty_amt_fgu, -- IDMNT_FGU,
    t.xpns_amt_fgu, -- EXP_FGU,
    t.delta_rsrvs, -- CHNG_RESRV,
    t.delta_ac_rsrvs, -- CHNG_AC_RESRV,
    t.delta_lae_rsrvs, -- CHNG_LAE,
    t.delta_lae_rsrv_fgu,
    t.delta_rsrvs_fgu,
	t.curnt_xch_us_rt,
    source_key

FROM
    AW_SRC.tirs_insight.claim_trans t
	INNER JOIN aw_src.tirs_insight.claim c ON t.clm_key = c.clm_key
	INNER JOIN aw_src.tirs_insight.trty_master tm ON c.trty_key = tm.trty_key
    CROSS JOIN (SELECT TOP 1 source_key FROM INSIGHT.dbo.sources WHERE source_name = 'tirs') AS s



