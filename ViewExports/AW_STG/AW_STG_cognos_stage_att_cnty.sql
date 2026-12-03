
CREATE VIEW cognos.stage_att_cnty
AS

 SELECT  ISNULL(be_id, ROW_NUMBER() OVER ( ORDER BY row_key )) AS be_id
         , BE_CD
         , BE_NAME
         , lower(convert(varchar(256)
                         , hashbytes('sha2_256'
                                     , CONCAT_WS(char(7)
                                                 , isnull(be_name, char(2))
                                                 , CAST(ISNULL(BE_CD, char(2)) AS VARCHAR(255))
                                                )
                                    )
			             , 2)
			    ) AS hash_value
 FROM  ( SELECT  DISTINCT tt.be_id AS be_id
                 , tt.CNTY_CD AS row_key
                 , s.BE_CD
                 , s.BE_NAME
         FROM  AW_STG.kalido.att_cnty s
         LEFT JOIN EDW_PREPROD.cognos.att_cnty tt ON s.BE_CD = tt.CNTY_CD
                   AND tt.end_date = '9999-12-31'                               
       ) source_data


