
CREATE  VIEW [rt].[dash_TIRS_Retention]
AS
    SELECT  SUM(ISNULL(retention_amt, 0)) AS retention_amt ,
            CONVERT(VARCHAR(75), LTRIM(RTRIM(trty_no)) + LTRIM(RTRIM(und_yr))) AS contract_nbr
    FROM    SRC_TIRS_DB.dbo.trty_limit tl (NOLOCK)
            INNER JOIN SRC_TIRS_DB.rt.trty_master tm (NOLOCK) ON tm.trty_key = tl.trty_key
    WHERE   1 = 1
            AND accum_lmt_flg = 'Y'
    GROUP BY CONVERT(VARCHAR(75), LTRIM(RTRIM(trty_no)) + LTRIM(RTRIM(und_yr))) 



