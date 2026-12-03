
CREATE VIEW cognos.stage_att_TRANSACTION_BROKER
AS

    SELECT  ISNULL(be_id, row_number() OVER ( ORDER BY row_key )) AS be_id ,
            be_cd ,
            be_name ,
			TRANSACTION_BROKER_LEGAL_,
            LOWER(CONVERT(VARCHAR(32),HashBytes('SHA1',
                                                             ( be_name 
															 + CAST(ISNULL(TRANSACTION_BROKER_LEGAL_, 0) AS VARCHAR(255))
															 )), 2)) AS hash_value
    FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
                        tt.TRANSACTION_BROKER_Code AS row_key ,
                        CAST(s.be_cd AS VARCHAR(50)) AS be_cd ,
                        CAST(s.be_name AS VARCHAR(255)) AS be_name ,
						CAST(s.TRANSACTION_BROKER_LEGAL_ AS VARCHAR(255)) AS TRANSACTION_BROKER_LEGAL_
              FROM      AW_STG.kalido.ATT_TRANSACTION_BROKER s
                        LEFT JOIN EDW_PREPROD.cognos.att_TRANSACTION_BROKER tt ON s.be_cd  = tt.TRANSACTION_BROKER_Code AND tt.end_date = '9999-12-31'                                       
            ) source_data  
    

