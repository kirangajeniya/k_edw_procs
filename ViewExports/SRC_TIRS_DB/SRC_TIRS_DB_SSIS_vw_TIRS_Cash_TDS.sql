





CREATE VIEW [SSIS].[vw_TIRS_Cash_TDS]




AS

SELECT
ISNULL(M.applied_amt,0) AS NET_APPL_AMT,
ISNULL(M.writeoff_amt,0) AS WRTOFF_AMT, 
ISNULL(M.applied_amt_gross,0) AS GRSS_APPL_AMT, 
CONVERT(VARCHAR,M.trty_no) + LTRIM(RTRIM(M.und_yr)) AS CNTRCT_NBR, 
---M.und_yr AS und_yr, 
M.recon_key AS RECON_CD, 
CASE WHEN m.recon_create_dt IS NULL THEN '1900M01D01' ELSE LEFT(convert(char(16), m.recon_create_dt, 20),4) + 'M' + SUBSTRING(convert(char(16), m.recon_create_dt, 20),6,2) + 'D' + SUBSTRING(convert(char(16), m.recon_create_dt, 20),9,2) END AS RECON_CRTD_DT,
CASE WHEN m.recon_touch_dt IS NULL THEN '1900M01D01' ELSE LEFT(convert(char(16), m.recon_touch_dt, 20),4) + 'M' + SUBSTRING(convert(char(16), m.recon_touch_dt, 20),6,2) + 'D' + SUBSTRING(convert(char(16), m.recon_touch_dt, 20),9,2) END AS RECON_LAST_REV_DT,
CASE WHEN m.applied_period IS NULL THEN '1900M01D01' ELSE LEFT(convert(char(16), m.applied_period, 20),4) + 'M' + SUBSTRING(convert(char(16), m.applied_period, 20),6,2) + 'D' + SUBSTRING(convert(char(16), m.applied_period, 20),9,2) END AS CASH_PRD_CLSD,
CASE WHEN m.partner_period IS NULL THEN '1900M01D01' ELSE LEFT(convert(char(16), m.partner_period, 20),4) + 'M' + SUBSTRING(convert(char(16), m.partner_period, 20),6,2) + 'D' + SUBSTRING(convert(char(16), m.partner_period, 20),9,2) END AS PRD_BOOK_ITEM,
---CONVERT(char(16), M.partner_period, 20) AS PRD_BOOK_ITEM, 
M.settl_curr_cd AS SETTL_CURR_CD, 
ISNULL(docs.curr_cd,M.settl_curr_cd) as ORIG_CURR_CD,
CASE ISNULL(docs.curr_cd,M.settl_curr_cd)
WHEN '001' THEN 'USD'
WHEN '003' THEN 'GBP'
WHEN '011' THEN 'CAD'
WHEN '024' THEN 'CHF'
WHEN '207' THEN 'EUR'
WHEN '082' THEN '082'
WHEN '216' THEN 'UAK'
WHEN '215' THEN '215'
WHEN '137' THEN 'CZK' 
ELSE 'USD'
END as ORIG_CURR_CD_Kalido, 
CASE SUM(M1.applied_amt) WHEN 0 THEN 0 ELSE M.settl_amt / SUM(M1.applied_amt) END AS RT_TO_SETTL_CURR, 
CASE SUM(M1.applied_amt) WHEN 0 THEN 0 ELSE M.applied_amt * (M.settl_amt / SUM(M1.applied_amt)) END AS NET_APPL_AMT_IN_SETTL_CURR,
m.cash_rd_key AS CASH_RD_CD,
m.recon_touch_dt,--added for CDC
m.touch_dt---added for CDC
FROM EDW_CASH_MASTER M INNER JOIN
EDW_CASH_MASTER M1 ON M.cash_rd_key = M1.cash_rd_key
LEFT OUTER JOIN
SRC_TIRS_DB.dbo.acct_doc docs ON M.recon_key = docs.recon_key
GROUP BY M.settl_curr_cd, M.applied_period, M.applied_amt, M.settl_amt, M.trty_no, M.und_yr, M.recon_key, M.writeoff_amt, M.applied_amt_gross, 
M.partner_period, M.cash_rd_key, docs.curr_cd,m.recon_touch_dt,m.recon_create_dt,m.touch_dt
HAVING      (M.trty_no IS NOT NULL) AND (M.und_yr IS NOT NULL)








