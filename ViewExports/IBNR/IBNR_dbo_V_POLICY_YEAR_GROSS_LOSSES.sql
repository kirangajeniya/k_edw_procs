
CREATE VIEW dbo.V_POLICY_YEAR_GROSS_LOSSES
AS
SELECT reporting_year as AY,
       policy_effective_year as PY,
       mapping_key as MAPPINGKEY,
       sum(total_reserve) AS Incurred,
       sum(total_recoveries) AS Recoveries,
       sum(total_paid) AS Paid,
       sum(total_reserve - total_paid) AS [Case]
from IBNR.dbo.DW_LOSSES_BY_RESERVE_GROUP
where mapping_key <> 37
group by reporting_year, policy_effective_year, mapping_key

