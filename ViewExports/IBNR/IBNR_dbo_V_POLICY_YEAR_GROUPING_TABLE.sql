
CREATE VIEW dbo.V_POLICY_YEAR_GROUPING_TABLE
AS
SELECT a.AY,b.PY,cast(c.mappingkey as int) as mappingkey,c.reservegroup
FROM (select distinct accident_year as AY from IBNR.dbo.DW_EARNINGS_BY_RESERVE_GROUP) a,
     (select distinct policy_eff_year as PY from IBNR.dbo.DW_EARNINGS_BY_RESERVE_GROUP) b,
     (SELECT distinct mappingkey,reservegroup from EDW_PREPROD.dbo.LOOKUP_DRAGON_DW_ALLOC_MAPPING_TABLE
             where mappingkey <> 37) c

