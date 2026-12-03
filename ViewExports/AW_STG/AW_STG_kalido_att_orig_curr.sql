
--SELECT be_cd, be_name FROM kalido.att_orig_curr order by be_cd, be_name
--SELECT DISTINCT be_cd, be_name FROM kalido.att_orig_curr order by be_cd, be_name

CREATE VIEW kalido.att_orig_curr
AS

    SELECT  OriginalCurrencyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            OriginalCurrencyName COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.OriginalCurrency 
    
	UNION

    SELECT  OrigCurrencyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            OrigCurrencyName COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.openbox.OriginalCurrency 
	--TIRS_STG_CBE_OriginalCurrency_LLYDS


