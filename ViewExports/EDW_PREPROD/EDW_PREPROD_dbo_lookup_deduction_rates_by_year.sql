
CREATE view dbo.lookup_deduction_rates_by_year AS (
SELECT  class ,
        COB_code ,
        source_system ,
        ISNULL(department,'NA') AS department  ,
        deduction_percentage ,
        year FROM SRC_LLOYDS_DB.lkp.deduction_rates_by_year
)


