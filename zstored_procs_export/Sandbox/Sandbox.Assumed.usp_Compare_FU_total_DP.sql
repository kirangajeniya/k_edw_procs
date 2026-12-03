-- Database: Sandbox
-- Schema: Assumed
-- Procedure: usp_Compare_FU_total_DP


--RS_TIRS_UNDERWRITTINGversus V_RS_TIRS_UNDERWRITTING
CREATE    PROCEDURE [Assumed].[usp_Compare_FU_total_DP]
as
drop table if exists  dbo.CompareResults
CREATE TABLE dbo.CompareResults (
    Formula NVARCHAR(100),
    OLD_Amount MONEY,
    FACT_Amount MONEY,
    logdate DATETIME
);
--SET ANSI_WARNINGS OFF;
DECLARE @CheckFormulaScript VARCHAR(120);
DECLARE @SQL NVARCHAR(MAX);

DECLARE formula_cursor CURSOR FOR
--select distinct top 5 FORMULA   from  [assumed].[ComparisonResultsClaims] 
select  DISTINCT MeasureCode
from EDW_PREPROD.assumed.DimMeasure where Entity='Premium'
and MeasureCode not like 'SUMMABLE_FUNDS_RELEASED_LOSSES%'
union all 
select  DISTINCT  MeasureCode + '_USD' from EDW_PREPROD.assumed.DimMeasure where Entity='Premium'
AND MeasureCode not in 
(
'SUMMABLE_UEPR_RPT_CURR1'
,'SUMMABLE_UEPR_RPT_CURR2'
,'SUMMABLE_DAC_RPT_CURR1'
,'SUMMABLE_DAC_RPT_CURR2'
,'SUMMABLE_FUNDS_RELEASED_LOSSES'
)
order by 1

OPEN formula_cursor;
FETCH NEXT FROM formula_cursor INTO @CheckFormulaScript;

WHILE @@FETCH_STATUS = 0
BEGIN
    SET @SQL = '
    WITH OLD AS (
        -- using original table
        SELECT ''OLD'' SRC, ''' + @CheckFormulaScript + ''' FORMULA, 
            SUM(' + @CheckFormulaScript + ') [Ammount]
        FROM Sandbox.dbo.RS_TIRS_UNDERWRITING_20250923 H
        --INNER JOIN EDW_PREPROD.dbo.MAP_CONTRACT_EDW M ON H.CONTRACT_NBR = M.CONTRACT_NBR COLLATE DATABASE_DEFAULT
        --    AND M.CNTRCT_SEC = ''$NOOID''
        WHERE 1 = 1
		--and  Source=''TIRS''
		and  reg_date>=''2025-01-01'' and reg_date<=''2025-09-01''
        HAVING ABS(SUM(' + @CheckFormulaScript + ')) > 0.009
    ), FACT AS (
        -- using view from FACT table
        SELECT ''FACT'' SRC, '''  + @CheckFormulaScript + ''' FORMULA, 
            SUM(' + @CheckFormulaScript + ') [Ammount]
        FROM Sandbox.dbo.V_RS_TIRS_UNDERWRITING_20250923 H with (nolock)
        --INNER JOIN EDW_PREPROD.dbo.MAP_CONTRACT_EDW M ON H.CONTRACT_NBR = M.CONTRACT_NBR COLLATE DATABASE_DEFAULT
        --    AND M.CNTRCT_SEC = ''$NOOID''
        WHERE 1 = 1
		--and  Source=''TIRS''
		and  reg_date>=''2025-01-01'' and reg_date<=''2025-09-01''
		HAVING ABS(SUM(' + @CheckFormulaScript + ')) > 0.009
    )
	
	INSERT INTO dbo.CompareResults (Formula, OLD_Amount, FACT_Amount, logdate)
    SELECT
    COALESCE(OLD.FORMULA, FACT.FORMULA) AS FORMULA,
    ISNULL(OLD.Ammount, 0) AS OLD_Amount,
    ISNULL(FACT.Ammount, 0) AS FACT_Amount,
    GETDATE() AS logdate
FROM OLD
FULL OUTER JOIN FACT ON OLD.FORMULA = FACT.FORMULA';

    EXEC sp_executesql @SQL;

    FETCH NEXT FROM formula_cursor INTO @CheckFormulaScript;
END;

CLOSE formula_cursor;
DEALLOCATE formula_cursor;

--truncate table  dbo.ComparisonResultsClaims
