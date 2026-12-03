
CREATE VIEW cognos.stage_att_TRANSACTION_LOB
AS

    SELECT  ISNULL(be_id, row_number() OVER ( ORDER BY row_key )) AS be_id ,
            be_cd ,
            be_name ,
            LOWER(CONVERT(VARCHAR(32),HashBytes('SHA1',
                                                             ( be_name )), 2)) AS hash_value
    FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
                        tt.TRANSACTION_LINE_OF_BUSIN AS row_key ,
                        CAST(s.be_cd AS VARCHAR(50)) AS be_cd ,
                        CAST(s.be_name AS VARCHAR(255)) AS be_name 
              FROM      AW_STG.kalido.ATT_TRANSACTION_LOB s
                        LEFT JOIN EDW_PREPROD.cognos.att_TRANSACTION_LOB tt ON s.be_cd  = tt.TRANSACTION_LINE_OF_BUSIN AND tt.end_date = '9999-12-31'                                       
            ) source_data  
    

