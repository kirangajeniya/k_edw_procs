
CREATE  VIEW tirs_insight.[raw_claim_transaction_external]
AS

    /**********************************************************************************
    **		Name:	tirs_insight.raw_claim_transaction_external
    **		Desc:	Used as the source for tirs external claim transactions.
    **
    **		Date:			Author:			Description:
    **		----------		-----------		--------------------------------------
    **		07/26/2012		Jeff Devine		Initial version
    **		08/30/2012		Jeff Devine		Refactor to match MTD rules 
    **
    **		
    **********************************************************************************/

    /* Note - this is more complex than most "raw" queries but this data requires 
     *  extra staging steps to get it in the shape we need. More logic is put here
     *  to keep the staging query from becoming a huge, unreadable mess. If the code
     *  does not have enough detail, ask Tom Quinn how TIRS external outstanding 
     *  losses when trying to calculate their MTD position.
     *
     */
    
	SELECT  byline_key ,
	        trty_key ,
	        trty_no ,
	        reg_dt ,
	        und_yr ,
	        create_dt ,
	        acct_from_dt ,
	        acct_to_dt ,
	        rpt_ofc_cd ,
	        lob_cd ,
	        orig_curr_cd ,
	        doc_type_cd ,
	        rpt_ofc_curr_cd ,
	        settl_curr_cd ,
	        SUM(loss_pd) AS loss_pd,
	        SUM(os_losses) AS os_losses,
	        orig_xch_rt ,
	        settl_xch_rt ,
	        SUM(loss_pd_usd) AS loss_pd_usd ,
	        SUM(os_losses_usd) AS os_losses_usd ,
	        is_reversal ,
	        source_key FROM (

	 SELECT
			act.byline_key,
			doc.trty_key, 
			doc.trty_no,
			doc.reg_dt,
			trty.und_yr,
			doc.create_dt,
			doc.acct_from_dt, 
			doc.acct_to_dt,
			doc.rpt_ofc_cd, 
			act.pr_cls_cd AS lob_cd,     
			doc.curr_cd AS orig_curr_cd, 
			doc.doc_type_cd,
			doc.rpt_ofc_curr_cd,
			doc.settl_curr_cd,
			CAST(act.loss_pd AS MONEY) as loss_pd,
			CAST(0 AS MONEY) as os_losses,
			orig_xch_rt.xch_rt AS orig_xch_rt,
			doc.rpt_ofc_xch_rt AS settl_xch_rt,
			CAST(act.loss_pd * orig_xch_rt.xch_rt AS MONEY) AS loss_pd_usd,                    
			CAST(0 AS MONEY) AS os_losses_usd,
			0 as is_reversal, -- This is used strictly as a mechanism to create a unique MD5 hash, it doesn't go past the staging view
			s.source_key
		FROM
			AW_SRC.tirs_insight.acct_doc doc
		INNER JOIN
			AW_SRC.tirs_insight.acct_byline act
				ON doc.doc_key = act.doc_key 
		INNER JOIN
			AW_SRC.tirs_insight.xrf_curr_cds AS orig_xch_rt 
				ON doc.curr_cd = orig_xch_rt.curr_cd 
				AND doc.reg_dt = orig_xch_rt.xch_rt_dt 
		LEFT JOIN 
			AW_SRC.tirs_insight.trty_master trty
				ON trty.trty_key = doc.trty_key
		CROSS JOIN (SELECT source_key FROM INSIGHT.dbo.sources WHERE source_name = 'tirs') AS s
		WHERE
			trty.clm_rpt_flg = 'N' -- Only include External Claims
			AND doc.doc_type_cd IN ('R','P') -- Only include entires with claim information (Reported is the doc type)   
			AND loss_pd <> 0 -- Only include transactions related paids
        
    UNION ALL 
    
    SELECT
        1 AS byline_key,
        trty_key, 
        trty_no,
        reg_dt,
        und_yr,
        reg_dt AS create_dt,
        acct_from_dt, 
        acct_to_dt,
        rpt_ofc_cd, 
        lob_cd,     
        orig_curr_cd, 
        '' AS doc_type_cd,
        rpt_ofc_curr_cd,
        settl_curr_cd,
        0.00 AS loss_pd,
        movement AS os_losses,
        NULL AS orig_xch_rt,
        NULL AS settl_xch_rt,
        0.00 AS loss_pd_usd,                    
        0.00 AS os_losses_usd,
        NULL AS is_reversal,
        source_key
    FROM
        tirs_insight.staged_raw_claim_transaction_external_losses
        CROSS JOIN (SELECT source_key FROM INSIGHT.dbo.sources WHERE source_name = 'tirs') AS s
		) AS a

		GROUP BY byline_key ,
	        trty_key ,
	        trty_no ,
	        reg_dt ,
	        und_yr ,
	        create_dt ,
	        acct_from_dt ,
	        acct_to_dt ,
	        rpt_ofc_cd ,
	        lob_cd ,
	        orig_curr_cd ,
	        doc_type_cd ,
	        rpt_ofc_curr_cd ,
	        settl_curr_cd ,

	        orig_xch_rt ,
	        settl_xch_rt ,

	        is_reversal ,
	        source_key




