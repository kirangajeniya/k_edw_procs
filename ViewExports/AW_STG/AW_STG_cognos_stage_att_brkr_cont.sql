
CREATE VIEW cognos.stage_att_brkr_cont
AS

    SELECT  ISNULL(be_id, row_number() OVER ( ORDER BY row_key )) AS be_id ,
            be_CD ,
            be_name ,
            BRKR_CONT_COMP_CD,
            BRKR_CONT_COMP_NM,
            BROKER_CONTACT_FIRST_NAME,
            BROKER_CONTACT_LAST_NAME,
            BROKER_CONTACT_TITLE,
            BROKER_CONTACT_PHONE,
            BROKER_CONTACT_EMAIL,
            LOWER(CONVERT(VARCHAR(32),HashBytes('SHA1',
                                                             ( be_name
                                                              + CAST(ISNULL(BRKR_CONT_COMP_CD,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(BRKR_CONT_COMP_NM,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(BROKER_CONTACT_FIRST_NAME,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(BROKER_CONTACT_LAST_NAME,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(BROKER_CONTACT_TITLE,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(BROKER_CONTACT_PHONE,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(BROKER_CONTACT_EMAIL,
                                                              0) AS VARCHAR(255))
                                                              )), 2)) AS hash_value
    FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
                        tt.brkr_cont_cd AS row_key ,
                        CAST(s.be_CD AS VARCHAR(50)) AS be_CD ,
                        CAST(s.be_name AS VARCHAR(255)) AS be_name ,
                        s.BRKR_CONT_COMP_CD,
                        s.BRKR_CONT_COMP_NM,
                        s.BROKER_CONTACT_FIRST_NAME,
                        s.BROKER_CONTACT_LAST_NAME,
                        s.BROKER_CONTACT_TITLE,
                        s.BROKER_CONTACT_PHONE,
                        s.BROKER_CONTACT_EMAIL
              FROM      AW_STG.kalido.ATT_brkr_cont s
                        LEFT JOIN EDW_PREPROD.cognos.att_brkr_cont tt ON s.be_CD  = tt.brkr_cont_CD                                        
            ) source_data  
    

