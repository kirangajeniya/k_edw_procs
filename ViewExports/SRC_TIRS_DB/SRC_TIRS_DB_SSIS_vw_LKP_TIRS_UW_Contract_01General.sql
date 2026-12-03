


CREATE VIEW [SSIS].[vw_LKP_TIRS_UW_Contract_01General]

AS
SELECT
trty_no,
und_yr,
PAYBACK,
RT_LN

FROM
(

SELECT
trty_no,
und_yr,
ROW_NUMBER() OVER(PARTITION BY trty_no,und_yr ORDER BY trty_key DESC) AS ROW_NUM,---max trty_key
CONVERT(VARCHAR, payback) AS PAYBACK,
CONVERT(VARCHAR, rt_on_line) AS RT_LN
FROM SRC_TIRS_DB.dbo.EDW_UW_01General
)v
WHERE ROW_NUM=1


UNION

SELECT 
-9999 AS trty_no,
'1900' AS und_yr,
'Uncoded' AS PAYBACK,
'Uncoded' AS RT_LN




