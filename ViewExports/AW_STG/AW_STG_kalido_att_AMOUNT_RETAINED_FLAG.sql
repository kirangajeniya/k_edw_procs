
CREATE VIEW kalido.att_AMOUNT_RETAINED_FLAG
AS

    SELECT  DISTINCT AMT_RETAINED_FLAG COLLATE DATABASE_DEFAULT AS be_cd ,
            case when AMT_RETAINED_FLAG='0' then 'Not Retained' else 'Retained' end COLLATE DATABASE_DEFAULT AS be_name,
			NULL AS [AMTRETAINEDCODE],
			NULL AS [AMTRETAINEDNAME]
    FROM    edw_staging.genius.TDS_Claims; 
    

