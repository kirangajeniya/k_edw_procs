
CREATE VIEW dbo.V_ALLOC_CEDEDIBNR as
SELECT c.MAPPINGKEY, c.RESERVEGROUP, c.CARRIER, c.TREATYNAME, c.TREATYLAYER, c.FINPRODGROUP, c.ACCIDENTYEAR,
c.POLEFFYR, c.TREATY_ID, c.BRANCH, c.LAYER_NUM, c.CEDEDEARNEDPREM, c.SUBJECTEARNPREM, c.CEDEPREMCHG_THRU_PRIOR_QTR,
c.SWINGRATED, c.MINRATE, c.LCF,c.commuteflag, c.commutedate, c.CEDEDEARNEDPREM_ADJUSTED, c.grp_cededearnedprem_adj, c.allocation_pct,
d.cededibnr*c.allocation_pct as new_cededibnr, d.cededlosschange*c.allocation_pct as new_cededlosschange from (
    SELECT a.MAPPINGKEY, a.RESERVEGROUP, a.CARRIER, a.TREATYNAME, a.TREATYLAYER, a.FINPRODGROUP, a.ACCIDENTYEAR,
    a.POLEFFYR, a.TREATY_ID, a.BRANCH, a.LAYER_NUM, a.CEDEDEARNEDPREM, a.SUBJECTEARNPREM, a.CEDEPREMCHG_THRU_PRIOR_QTR,
    a.SWINGRATED, a.MINRATE, a.LCF,a.commuteflag, a.commutedate, a.CEDEDEARNEDPREM_ADJUSTED, b.grp_cededearnedprem_adj,
    case when ISNULL(a.commuteflag,'N') = 'Y' and a.commutedate is not null then 0 else CASE when ISNULL(b.grp_cededearnedprem_adj,0) <>0 THEN a.cededearnedprem_adjusted/b.grp_cededearnedprem_adj ELSE 0 END END as allocation_pct
    FROM 
		IBNR.dbo.V_ALLOC_CEDED_PREMIUM_ADJUSTED a LEFT OUTER JOIN
		IBNR.dbo.V_ALLOC_GRP_CEDEDEARNPREM_ADJ b ON 
			a.accidentyear = b.accidentyear
		AND a.mappingkey = b.mappingkey) c, IBNR.dbo.DW_ALLOC_INPUT_TABLE d
where c.accidentyear = d.accidentyear
AND c.mappingkey = d.mappingkey
-- END V_ALLOC_CEDEDIBNR

