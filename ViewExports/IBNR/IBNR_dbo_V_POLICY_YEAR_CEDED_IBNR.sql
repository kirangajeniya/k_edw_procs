
CREATE VIEW dbo.V_POLICY_YEAR_CEDED_IBNR
AS
SELECT a.AccidentYear as AY,
       a.PolicyYear as PY,
       a.mappingkey as MAPPINGKEY,
       cast(sum(a.CededIBNR) as money) as CededIBNR
FROM  (select cast(MappingKey as int) as mappingkey, AccidentYear, PolicyYear, CededIBNR
       from IBNR.dbo.IBNR_History_WorkTable_Ceded_Dragon
       where SunPeriod = (select SunPeriod from IBNR.dbo.DW_TOTAL_ULAE)
       and PolicySource = 'DRAGON'
       union all
       select cast(DRG_RESERVEMAPPINGKEY as int) as mappingkey, AccidentYear, PolicyYear, CededIBNR
       from IBNR.dbo.IBNR_History_US_CAT
       where SunPeriod = (select SunPeriod from IBNR.dbo.DW_TOTAL_ULAE)
       and PolicySource = 'DRAGON') a
where a.mappingkey <> 37
group by a.AccidentYear, a.PolicyYear, a.mappingkey

