
CREATE VIEW dbo.V_POLICY_YEAR_GROSS_IBNR
AS
SELECT a.AccidentYear as AY,
       a.PolicyYear as PY,
       a.mappingkey as MAPPINGKEY,
       cast(sum(a.GrossIBNR) as money) as IBNR
FROM  (select cast(DRG_RESERVEMAPPINGKEY as int) as mappingkey, AccidentYear, PolicyYear, GrossIBNR
       from IBNR.dbo.IBNR_History_WorkTable_Gross
       where SunPeriod = (select SunPeriod from IBNR.dbo.DW_TOTAL_ULAE)
       and PolicySource = 'DRAGON'
       union all
       select cast(DRG_RESERVEMAPPINGKEY as int) as mappingkey, AccidentYear, PolicyYear, GrossIBNR
       from IBNR.dbo.IBNR_History_US_CAT
       where SunPeriod = (select SunPeriod from IBNR.dbo.DW_TOTAL_ULAE)
       and PolicySource = 'DRAGON') a
where a.mappingkey <> 37
group by a.AccidentYear, a.PolicyYear, a.mappingkey

