-- Database: Sandbox
-- Schema: Assumed
-- Procedure: usp_Compare_FUW_test


create     PROCEDURE [Assumed].[usp_Compare_FUW_test]
as

drop table if exists dbo.CompareResultsDetails;
CREATE TABLE dbo.CompareResultsDetails (
    SRC NVARCHAR(10),
    FORMULA NVARCHAR(150),
    CONTRACT_NBR NVARCHAR(50),
    TIRS_ORIG_CURR_CD NVARCHAR(10),
    lob_name NVARCHAR(100),
    L01 NVARCHAR(100),
    L02 NVARCHAR(100),
    L03 NVARCHAR(100),
    L04 NVARCHAR(100),
    L05 NVARCHAR(100),
    L06 NVARCHAR(100),
    L07 NVARCHAR(100),
    L08 NVARCHAR(100),
    L09 NVARCHAR(100),
    L10 NVARCHAR(100),
    MBU NVARCHAR(100),
    GD1 NVARCHAR(100),
    GD8 NVARCHAR(100),
    RPTCURR1_CD NVARCHAR(10),
    RPTCURR2_CD NVARCHAR(10),
    RPTCURR1 MONEY,
    RPTCURR2 MONEY,
    Period NVARCHAR(7),
    InsurerCode NVARCHAR(50),
    Description NVARCHAR(255),
    reg_date DATE,
    UNDERWRITING_YEAR NVARCHAR(10),
    FINANCIAL_LOB NVARCHAR(100),
    T9_CODE NVARCHAR(50),
    SunBranchCode NVARCHAR(50),
    aslob NVARCHAR(100),
    Ammount MONEY,
    logdate DATETIME DEFAULT GETDATE()
);

DECLARE @CheckFormulaScript VARCHAR(100);
DECLARE @SQL NVARCHAR(MAX);

DECLARE formula_cursor CURSOR FOR
select  DISTINCT  top 1 MeasureCode
from EDW_PREPROD.assumed.DimMeasure where Entity='Premium'
AND MeasureCode not in 
('SUMMABLE_FUNDS_RELEASED_LOSSES'
)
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

OPEN formula_cursor;
FETCH NEXT FROM formula_cursor INTO @CheckFormulaScript;

WHILE @@FETCH_STATUS = 0
BEGIN
    SET @SQL = '
    WITH OLD AS (
        SELECT ''OLD'' SRC, ''' + @CheckFormulaScript + ''' FORMULA, H.CONTRACT_NBR,
            ISNULL(H.TIRS_ORIG_CURR_CD, '''') TIRS_ORIG_CURR_CD,
            ISNULL(H.lob_name, '''') lob_name,
            ISNULL(H.L01, '''') L01,
            ISNULL(H.L02, '''') L02,
            ISNULL(H.L03, '''') L03,
            ISNULL(H.L04, '''') L04,
            ISNULL(H.L05, '''') L05,
            ISNULL(H.L06, '''') L06,
            ISNULL(H.L07, '''') L07,
            ISNULL(H.L08, '''') L08,
            ISNULL(H.L09, '''') L09,
            ISNULL(H.L10, '''') L10,
            ISNULL(H.MBU, '''') MBU,
            ISNULL(H.GD1, '''') GD1,
            IIF(ISNULL(H.L01, '''') = ''ASC'', ''OTHERS'', '''') AS GD8, 
            ISNULL(H.RPTCURR1_CD, '''') RPTCURR1_CD, 
            ISNULL(H.RPTCURR2_CD, '''') RPTCURR2_CD, 
            ISNULL(H.RPTCURR1, 0) RPTCURR1, 
            ISNULL(H.RPTCURR2,0) RPTCURR2, 
            CONVERT(VARCHAR(4), YEAR(reg_date)) + ''-'' + CONVERT(VARCHAR(2), RIGHT(''0'' + CONVERT(VARCHAR(2), MONTH(reg_date)), 2)) AS Period, 
            ISNULL(H.InsurerCode, '''') InsurerCode, 
            ISNULL(H.RPT_OFC_NM, '''') Description, 
            ISNULL(H.reg_date, '''') reg_date, 
            ISNULL(H.UNDERWRITING_YEAR, '''') UNDERWRITING_YEAR, 
            ISNULL(H.FINANCIAL_LOB, '''') FINANCIAL_LOB, 
            ISNULL(H.T9_CODE, '''') T9_CODE, 
            ISNULL(H.T7_CODE, '''') SunBranchCode, 
            ISNULL(H.aslob, '''') aslob,
            SUM(' + @CheckFormulaScript + ') [Ammount]
        FROM Sandbox.dbo.RS_TIRS_UNDERWRITING_20250923 H
        WHERE 1 = 1
		and  reg_date=''2025-09-01''
        GROUP BY H.CONTRACT_NBR, H.TIRS_ORIG_CURR_CD, H.lob_name, H.L01, H.L02, H.L03, H.L04, H.L05, H.L06, H.L07, H.L08, H.L09, H.L10, H.MBU, H.GD1, IIF(H.L01 = ''ASC'', ''OTHERS'', ''''), H.RPTCURR1_CD, ISNULL(H.RPTCURR2_CD, ''''), H.RPTCURR1, H.RPTCURR2, CONVERT(VARCHAR(4), YEAR(reg_date)) + ''-'' + CONVERT(VARCHAR(2), RIGHT(''0'' + CONVERT(VARCHAR(2), MONTH(reg_date)), 2)), H.InsurerCode, H.RPT_OFC_NM, H.reg_date, H.UNDERWRITING_YEAR, H.FINANCIAL_LOB, H.T9_CODE, ISNULL(H.T7_CODE, ''''), H.aslob
        HAVING ABS(SUM(' + @CheckFormulaScript + ')) > 0.009
    )
	, 
	FACT AS (
        SELECT ''FACT'' SRC, ''' + @CheckFormulaScript + ''' FORMULA, H.CONTRACT_NBR, 
            ISNULL(H.TIRS_ORIG_CURR_CD, '''') TIRS_ORIG_CURR_CD,
            ISNULL(H.lob_name, '''') lob_name,
            ISNULL(H.L01, '''') L01,
            ISNULL(H.L02, '''') L02,
            ISNULL(H.L03, '''') L03,
            ISNULL(H.L04, '''') L04,
            ISNULL(H.L05, '''') L05,
            ISNULL(H.L06, '''') L06,
            ISNULL(H.L07, '''') L07,
            ISNULL(H.L08, '''') L08,
            ISNULL(H.L09, '''') L09,
            ISNULL(H.L10, '''') L10,
            ISNULL(H.MBU, '''') MBU,
            ISNULL(H.GD1, '''') GD1,
            IIF(ISNULL(H.L01, '''') = ''ASC'', ''OTHERS'', '''') AS GD8, 
            ISNULL(H.RPTCURR1_CD, '''') RPTCURR1_CD, 
            ISNULL(H.RPTCURR2_CD, '''') RPTCURR2_CD, 
            ISNULL(H.RPTCURR1, 0) RPTCURR1, 
            ISNULL(H.RPTCURR2, 0) RPTCURR2, 
            CONVERT(VARCHAR(4), YEAR(reg_date)) + ''-'' + CONVERT(VARCHAR(2), RIGHT(''0'' + CONVERT(VARCHAR(2), MONTH(reg_date)), 2)) AS Period, 
            ISNULL(H.InsurerCode, '''') InsurerCode, 
            ISNULL(H.RPT_OFC_NM, '''') Description, 
            ISNULL(H.reg_date, '''') reg_date, 
            ISNULL(H.UNDERWRITING_YEAR, '''') UNDERWRITING_YEAR, 
            ISNULL(H.FINANCIAL_LOB, '''') FINANCIAL_LOB, 
            ISNULL(H.T9_CODE, '''') T9_CODE, 
            ISNULL(H.T7_CODE, '''') SunBranchCode, 
            ISNULL(H.aslob, '''') aslob,
            -SUM(' + @CheckFormulaScript + ') [Ammount]
        FROM Sandbox.dbo.V_RS_TIRS_UNDERWRITING_20250923 H with (nolock)
        WHERE 1 = 1
		and  reg_date=''2025-09-01''
        GROUP BY H.CONTRACT_NBR, H.TIRS_ORIG_CURR_CD, H.lob_name, H.L01, H.L02, H.L03, H.L04, H.L05, H.L06, H.L07, H.L08, H.L09, H.L10, H.MBU, H.GD1, IIF(H.L01 = ''ASC'', ''OTHERS'', ''''), H.RPTCURR1_CD, ISNULL(H.RPTCURR2_CD, ''''), H.RPTCURR1, H.RPTCURR2, CONVERT(VARCHAR(4), YEAR(reg_date)) + ''-'' + CONVERT(VARCHAR(2), RIGHT(''0'' + CONVERT(VARCHAR(2), MONTH(reg_date)), 2)), H.InsurerCode, H.RPT_OFC_NM, H.reg_date, H.UNDERWRITING_YEAR, H.FINANCIAL_LOB, H.T9_CODE, ISNULL(H.T7_CODE, ''''), H.aslob
        HAVING ABS(SUM(' + @CheckFormulaScript + ')) > 0.009
    )'
	SET @SQL += '
	,	U AS (
  SELECT H.SRC COLLATE DATABASE_DEFAULT as SRC, H.FORMULA COLLATE DATABASE_DEFAULT as FORMULA, H.CONTRACT_NBR COLLATE DATABASE_DEFAULT AS CONTRACT_NBR, H.TIRS_ORIG_CURR_CD COLLATE DATABASE_DEFAULT AS TIRS_ORIG_CURR_CD, H.lob_name COLLATE DATABASE_DEFAULT AS lob_name, H.L01 COLLATE DATABASE_DEFAULT AS L01, H.L02 COLLATE DATABASE_DEFAULT AS L02, H.L03 COLLATE DATABASE_DEFAULT AS L03, H.L04 COLLATE DATABASE_DEFAULT AS L04, H.L05 COLLATE DATABASE_DEFAULT AS L05, H.L06 COLLATE DATABASE_DEFAULT AS L06, H.L07 COLLATE DATABASE_DEFAULT AS L07, H.L08 COLLATE DATABASE_DEFAULT AS L08, H.L09 COLLATE DATABASE_DEFAULT AS L09, H.L10 COLLATE DATABASE_DEFAULT AS L10, H.MBU COLLATE DATABASE_DEFAULT AS MBU, H.GD1 COLLATE DATABASE_DEFAULT AS GD1, H.GD8 COLLATE DATABASE_DEFAULT AS GD8, H.RPTCURR1_CD COLLATE DATABASE_DEFAULT AS RPTCURR1_CD, H.RPTCURR2_CD COLLATE DATABASE_DEFAULT AS RPTCURR2_CD, H.RPTCURR1 AS RPTCURR1, H.RPTCURR2 AS RPTCURR2, H.Period COLLATE DATABASE_DEFAULT AS Period, H.InsurerCode COLLATE DATABASE_DEFAULT AS InsurerCode, H.Description COLLATE DATABASE_DEFAULT AS Description, H.reg_date AS reg_date, H.UNDERWRITING_YEAR COLLATE DATABASE_DEFAULT AS UNDERWRITING_YEAR, H.FINANCIAL_LOB COLLATE DATABASE_DEFAULT AS FINANCIAL_LOB, H.T9_CODE COLLATE DATABASE_DEFAULT AS T9_CODE, H.SunBranchCode COLLATE DATABASE_DEFAULT AS SunBranchCode, H.aslob COLLATE DATABASE_DEFAULT AS aslob, H.Ammount AS Ammount
FROM OLD as H
UNION ALL
SELECT H.SRC, H.FORMULA, H.CONTRACT_NBR, H.TIRS_ORIG_CURR_CD, H.lob_name, H.L01, H.L02, H.L03, H.L04, H.L05, H.L06, H.L07, H.L08, H.L09, H.L10, H.MBU, H.GD1, H.GD8, H.RPTCURR1_CD, H.RPTCURR2_CD, H.RPTCURR1, H.RPTCURR2, H.Period, H.InsurerCode, H.Description, H.reg_date, H.UNDERWRITING_YEAR, H.FINANCIAL_LOB, H.T9_CODE, H.SunBranchCode, H.aslob, H.Ammount
FROM FACT H
)'
SET @SQL += '
INSERT INTO dbo.CompareResultsDetails (
    SRC, FORMULA, CONTRACT_NBR, TIRS_ORIG_CURR_CD, lob_name, L01, L02, L03, L04, L05, L06, L07, L08, L09, L10,
    MBU, GD1, GD8, RPTCURR1_CD, RPTCURR2_CD, RPTCURR1, RPTCURR2, [Period], InsurerCode, [Description],
    reg_date, UNDERWRITING_YEAR, FINANCIAL_LOB, T9_CODE, SunBranchCode, aslob, Ammount
)
SELECT
    SRC, FORMULA, CONTRACT_NBR, TIRS_ORIG_CURR_CD, lob_name, L01, L02, L03, L04, L05, L06, L07, L08, L09, L10,
    MBU, GD1, GD8, RPTCURR1_CD, RPTCURR2_CD, RPTCURR1, RPTCURR2, [Period], InsurerCode, [Description],
    reg_date, UNDERWRITING_YEAR, FINANCIAL_LOB, T9_CODE, SunBranchCode, aslob, Ammount
FROM U';
		--SELECT @SQL;
  EXEC sp_executesql @SQL;

    FETCH NEXT FROM formula_cursor INTO @CheckFormulaScript;
END;

CLOSE formula_cursor;
DEALLOCATE formula_cursor;