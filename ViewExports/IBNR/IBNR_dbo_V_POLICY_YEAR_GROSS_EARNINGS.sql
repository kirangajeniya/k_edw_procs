
CREATE VIEW dbo.V_POLICY_YEAR_GROSS_EARNINGS
AS
SELECT accident_year as AY,
       policy_eff_year as PY,
       mapping_key as MAPPINGKEY,
       sum(earned_premium_usd) AS Earnings
FROM IBNR.dbo.DW_EARNINGS_BY_RESERVE_GROUP
where mapping_key <> 37
group by accident_year, policy_eff_year, mapping_key

