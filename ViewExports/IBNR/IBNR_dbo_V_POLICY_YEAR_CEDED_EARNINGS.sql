
CREATE VIEW dbo.V_POLICY_YEAR_CEDED_EARNINGS
AS
select YEAR(earn.accounting_period_date) as AY,
       earn.policy_effective_year as PY,
       cast(map.mappingkey as int) as MAPPINGKEY,
       sum(earn.earned_ceded_premium_usd)*-1 as CededEarnings
from AW_EDW.legacy.reins_summary_totals_acctg earn
    inner join EDW_PREPROD.dbo.LOOKUP_DRAGON_DW_ALLOC_MAPPING_TABLE map on earn.fin_prod_group = map.FINANCIAL_PRODUCT_GRP
where earn.policy_source = 'DRAGON'
and earn.accounting_period <= (select AccountingPeriod from IBNR.dbo.DW_TOTAL_ULAE)
and map.mappingkey <> 37
group by YEAR(earn.accounting_period_date), earn.policy_effective_year, map.mappingkey

