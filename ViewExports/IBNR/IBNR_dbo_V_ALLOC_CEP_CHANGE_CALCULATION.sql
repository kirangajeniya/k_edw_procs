CREATE VIEW dbo.V_ALLOC_CEP_CHANGE_CALCULATION AS
select c.MAPPINGKEY,c.RESERVEGROUP,c.CARRIER,c.TREATYNAME,c.TREATYLAYER,c.FINPRODGROUP,
       c.ACCIDENTYEAR,c.POLEFFYR,c.TREATY_ID,c.BRANCH,c.LAYER_NUM,c.commuteflag, c.commutedate,
       c.CEDEDEARNEDPREM,c.SUBJECTEARNPREM,
       c.CEDEPREMCHG_THRU_PRIOR_QTR,c.SWINGRATED,c.MINRATE,C.LCF,c.CEDEDEARNEDPREM_ADJUSTED,c.GRP_CEDEDEARNEDPREM_ADJ,
       c.ALLOCATION_PCT,c.NEW_CEDEDIBNR,c.NEW_CEDEDLOSSCHANGE,c.CEDED_PAID_LAYER1,c.CEDED_INC_LAYER1,c.NEW_CEDEDEARNPREM,
       c.new_cededearnprem-(c.cededearnedprem+c.cedepremchg_thru_prior_qtr) as cededpremiumchg from
   (SELECT a.mappingkey, a.reservegroup, a.carrier, a.treatyname,
           a.treatylayer, a.finprodgroup, a.accidentyear, a.poleffyr,
           a.treaty_id, a.branch, a.layer_num, a.cededearnedprem,
           a.subjectearnprem, a.cedepremchg_thru_prior_qtr, a.swingrated,
           a.minrate, A.LCF, a.commuteflag, a.commutedate, a.cededearnedprem_adjusted, a.grp_cededearnedprem_adj,
           a.allocation_pct, a.new_cededibnr, a.new_cededlosschange,
           ISNULL(b.ceded_paid_layer1,0) as ceded_paid_layer1, ISNULL(b.ceded_incurred_layer1,0) as ceded_inc_layer1,
           case when a.swingrated = 'No' then a.CEDEDEARNEDPREM else 
           case when (ISNULL(a.commuteflag,'N') = 'Y' and a.commutedate is not null) or a.accidentyear < (select YEAR(max(ACCOUNTING_PERIOD)) FROM IBNR.dbo.DW_REINS_SUMMARY_TOTALS_ACCTG) then
           round((a.minrate*a.subjectearnprem)+((ISNULL(b.ceded_incurred_layer1,0)+a.new_cededibnr)*a.LCF),2) else a.CEDEDEARNEDPREM end end as new_cededearnprem
    FROM IBNR.dbo.V_ALLOC_CEDEDIBNR a LEFT OUTER JOIN IBNR.dbo.V_ALLOC_CEDED_INCURRED_LAYER1 b
    ON a.carrier = b.reins_carrier
    and a.branch = b.branch 
    and a.treatyname = b.treatyname 
    and a.treatylayer = b.fintreaty 
    and a.finprodgroup = b.finproductgroup 
    and a.accidentyear = b.accidentyear 
    and a.poleffyr = b.poleffyear ) c
