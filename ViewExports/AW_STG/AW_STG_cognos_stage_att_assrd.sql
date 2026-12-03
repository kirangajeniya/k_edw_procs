
CREATE VIEW cognos.stage_att_assrd
AS

    SELECT ISNULL(be_id, ROW_NUMBER() OVER ( ORDER BY row_key )) AS be_id ,
            be_cd ,
            be_name ,
            ASSRD_ADDR_1 ,
            ASSRD_ADDR_2 ,
            ASSRD_ADDR_3 ,
            ASSRD_ADDR_4 ,
            ASSRD_ADDR_5 ,
            ASSRD_REG ,
            ASSRD_CTRY ,
            ASSRD_ST ,
            ASSRD_NAIC ,
            ASSRD_LEGAL_NM ,
            ASSRD_ADDR_NM ,
            ASSRD_ADDR ,
            ASSRD_POSTAL_CD ,
            ASSRD_FORTUNE_500 ,
            ASSRD_MKT_CAP ,
            ASSRD_ANN_REV ,
            ASSRD_D_AND_B ,
            ASSRD_PHONE_NBR ,
            ASSRD_TICKER ,
            ASSRD_AM_BEST ,
            ASSRD_NFP_FLG ,
            ASSRD_FAX_NBR ,
            ASSURED_GENERAL_1 ,
            ASSURED_GENERAL_2 ,
            ASSURED_TOTAL_REVENUE ,
            ASSR_RPII_FLG ,
            LOWER(CONVERT(VARCHAR(32),HASHBYTES('SHA1',
                                                             ( be_name
                                                              + CAST(ISNULL(ASSRD_ADDR_1,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(ASSRD_ADDR_2,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(ASSRD_ADDR_3,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(ASSRD_ADDR_4,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(ASSRD_ADDR_5,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(ASSRD_REG,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(ASSRD_CTRY,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(ASSRD_ST,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(ASSRD_NAIC,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(ASSRD_LEGAL_NM,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(ASSRD_ADDR_NM,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(ASSRD_POSTAL_CD,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(ASSRD_FORTUNE_500,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(ASSRD_MKT_CAP,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(ASSRD_ANN_REV,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(ASSRD_D_AND_B,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(ASSRD_PHONE_NBR,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(ASSRD_TICKER,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(ASSRD_AM_BEST,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(ASSRD_NFP_FLG,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(ASSRD_FAX_NBR,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(ASSURED_GENERAL_1,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(ASSURED_GENERAL_2,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(ASSURED_TOTAL_REVENUE,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(ASSR_RPII_FLG,
                                                              0) AS VARCHAR(255)) )), 2)) AS hash_value
    FROM    ( SELECT    DISTINCT tt.be_id AS be_id ,
                        tt.assrd_cd AS row_key ,
                        CAST(s.be_cd AS VARCHAR(100)) AS be_cd ,
                        ETL.dbo.TRIM_ALL(CAST(s.be_name AS VARCHAR(255))) AS be_name ,
                        s.ASSRD_ADDR_1 ,
                        s.ASSRD_ADDR_2 ,
                        s.ASSRD_ADDR_3 ,
                        s.ASSRD_ADDR_4 ,
                        s.ASSRD_ADDR_5 ,
                        s.ASSRD_REG ,
                        s.ASSRD_CTRY ,
                        s.ASSRD_ST ,
                        s.ASSRD_NAIC ,
                        ETL.dbo.TRIM_ALL(s.ASSRD_LEGAL_NM) as ASSRD_LEGAL_NM,
                        s.ASSRD_ADDR_NM ,
                        s.ASSRD_ADDR ,
                        s.ASSRD_POSTAL_CD ,
                        s.ASSRD_FORTUNE_500 ,
                        s.ASSRD_MKT_CAP ,
                        s.ASSRD_ANN_REV ,
                        s.ASSRD_D_AND_B ,
                        s.ASSRD_PHONE_NBR ,
                        s.ASSRD_TICKER ,
                        s.ASSRD_AM_BEST ,
                        s.ASSRD_NFP_FLG ,
                        s.ASSRD_FAX_NBR ,
                        s.ASSURED_GENERAL_1 ,
                        s.ASSURED_GENERAL_2 ,
                        s.ASSURED_TOTAL_REVENUE ,
                        s.ASSR_RPII_FLG
              FROM      AW_STG.kalido.ATT_assrd s
                        LEFT JOIN EDW_PREPROD.cognos.att_assrd tt ON s.be_cd = tt.assrd_cd AND tt.end_date = '9999-12-31'
            ) source_data  
    



