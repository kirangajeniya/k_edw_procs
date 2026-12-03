

CREATE VIEW [cognos].[stage_att_TRANSACTION_ASSURED]
AS

    SELECT  ISNULL(be_id, ROW_NUMBER() OVER ( ORDER BY row_key )) AS be_id ,
            be_cd ,
            be_name ,
			TRX_ASSURED_LEGAL_NAME,
            LOWER(CONVERT(VARCHAR(32),HASHBYTES('SHA1',
                                                             ( be_name 
															  + CAST(ISNULL(TRX_ASSURED_LEGAL_NAME, 0) AS VARCHAR(255))
															 )), 2)) AS hash_value
    FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
                        tt.TRANSACTION_ASSURED_CODE AS row_key ,
                        CAST(s.be_cd AS VARCHAR(100)) AS be_cd ,
                        CAST(s.be_name AS VARCHAR(255)) AS be_name,
						CAST(s.TRX_ASSURED_LEGAL_NAME AS VARCHAR(255)) AS TRX_ASSURED_LEGAL_NAME
              FROM      AW_STG.kalido.ATT_TRANSACTION_ASSURED s
                        LEFT JOIN EDW_PREPROD.cognos.att_TRANSACTION_ASSURED tt ON s.be_cd  = tt.TRANSACTION_ASSURED_CODE  AND tt.end_date = '9999-12-31'                                      
            ) source_data  
    



