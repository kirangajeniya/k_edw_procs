
CREATE VIEW cognos.stage_att_NRTV_GRP
AS

    SELECT  ISNULL(be_id, row_number() OVER ( ORDER BY row_key )) AS be_id ,
            be_cd ,
            be_name ,
			DOC_PATH,
            LOWER(CONVERT(VARCHAR(32),HashBytes('SHA1',
                                                             ( be_name 
															   + CAST(ISNULL(DOC_PATH,0) AS VARCHAR(255)) )), 2)) AS hash_value
    FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
                        tt.NRTV_GRP_cd AS row_key ,
                        CAST(s.be_cd AS VARCHAR(50)) AS be_cd ,
                        CAST(s.be_name AS VARCHAR(255)) AS be_name, 
						s.DOC_PATH
              FROM      AW_STG.kalido.ATT_NRTV_GRP s
                        LEFT JOIN EDW_PREPROD.cognos.att_NRTV_GRP tt ON s.be_cd  = tt.NRTV_GRP_CD AND tt.end_date = '9999-12-31'                                 
            ) source_data  
    

