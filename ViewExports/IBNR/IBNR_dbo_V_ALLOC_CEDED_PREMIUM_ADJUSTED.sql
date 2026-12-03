
CREATE VIEW dbo.V_ALLOC_CEDED_PREMIUM_ADJUSTED as 
SELECT a.MAPPINGKEY,a.RESERVEGROUP,a.CARRIER,a.TREATYNAME,a.TREATYLAYER,a.FINPRODGROUP,a.ACCIDENTYEAR,a.POLEFFYR,
a.TREATY_ID,a.BRANCH,a.LAYER_NUM,a.CEDEDEARNEDPREM,a.SUBJECTEARNPREM,a.CEDEPREMCHG_THRU_PRIOR_QTR, b.swingrated, b.minrate, b.lcf,b.commuteflag, b.commutedate,
case when b.swingrated = 'No' or a.accidentyear = (select year(max(ACCOUNTING_PERIOD)) FROM IBNR.dbo.DW_REINS_SUMMARY_TOTALS_ACCTG) or
          a.cededearnedprem = 0 then a.cededearnedprem else a.cededearnedprem+a.cedepremchg_thru_prior_qtr-(a.subjectearnprem*b.minrate) end as cededearnedprem_adjusted
from (select s.MAPPINGKEY,s.RESERVEGROUP,s.CARRIER,s.TREATYNAME,s.TREATYLAYER,s.FINPRODGROUP,
             s.ACCIDENTYEAR,s.POLEFFYR,s.TREATY_ID,s.BRANCH,s.LAYER_NUM,s.CEDEDEARNEDPREM,s.SUBJECTEARNPREM,
             ISNULL(t.cedepremchg_thru_prior_qtr,0) as cedepremchg_thru_prior_qtr
             from IBNR.dbo.V_ALLOC_CEDED_PREM_CURRQTR s LEFT OUTER JOIN IBNR.dbo.V_ALLOC_CEDED_PREMCHG_PRIORQTR t
             ON s.carrier=t.carrier
             and s.poleffyr=t.poleffyr
             and s.branch=t.branch
             and s.layer_num=t.layer_num 
             and s.treaty_id=t.treaty_id
             and s.accidentyear=t.accidentyear 
             and s.finprodgroup=t.finprodgroup) a, IBNR.dbo.DW_TREATY_LAYER_RATIOS b
WHERE a.treaty_id = b.treaty_id
and a.layer_num = b.layer_num

