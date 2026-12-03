
CREATE VIEW cognos.stage_att_TRANSACTION_INSURER
AS

    SELECT  ISNULL(be_id, row_number() OVER ( ORDER BY row_key )) AS be_id ,
            be_cd ,
            be_name ,
			TRX_ASSURER_LEGAL_NAME,
            LOWER(CONVERT(VARCHAR(32),HashBytes('SHA1',
                                                             ( be_name 
															 + CAST(ISNULL(TRX_ASSURER_LEGAL_NAME, 0) AS VARCHAR(255))
															 )), 2)) AS hash_value
    FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
                        tt.TRANSACTION_INSURER_CODE AS row_key ,
                        CAST(s.be_cd AS VARCHAR(50)) AS be_cd ,
                        CAST(s.be_name AS VARCHAR(255)) AS be_name,
						CAST(s.TRX_ASSURER_LEGAL_NAME AS VARCHAR(255))TRX_ASSURER_LEGAL_NAME
              FROM      AW_STG.kalido.ATT_TRANSACTION_INSURER s
                        LEFT JOIN EDW_PREPROD.cognos.att_TRANSACTION_INSURER tt ON s.be_cd  = tt.TRANSACTION_INSURER_CODE  AND tt.end_date = '9999-12-31'                                      
            ) source_data  
    

