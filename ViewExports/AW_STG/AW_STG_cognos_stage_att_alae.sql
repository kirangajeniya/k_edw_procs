
CREATE VIEW cognos.stage_att_alae
AS
/*

SELECT * FROM      AW_STG.kalido.att_alae s
SELECT * FROM      AW_STG.cognos.stage_att_alae
SELECT hash_value, COUNT(*) FROM cognos.stage_att_alae GROUP BY hash_value HAVING COUNT(*) > 1 ORDER BY hash_value
SELECT * FROM      edw_preprod.dbo.att_alae s
SELECT * FROM      edw_preprod.cognos.att_alae

*/
SELECT ISNULL(be_id, ROW_NUMBER() OVER (ORDER BY row_key)) AS be_id,
       BE_CD,
       BE_NAME,
       LOWER(CONVERT(
                        VARCHAR(256),
                        HASHBYTES(
                                     'sha2_256',
                                     CONCAT_WS(
                                                  CHAR(7),
                                                  ISNULL(BE_NAME, CHAR(2)),
                                                  CAST(ISNULL(BE_CD, CHAR(2)) AS VARCHAR(255))
                                              )
                                 ),
                        2
                    )
            ) AS hash_value
FROM
(
    SELECT DISTINCT
           tt.be_id AS be_id,
           tt.ALAE_CD AS row_key,
           s.BE_CD,
           s.BE_NAME
    FROM AW_STG.kalido.att_alae s
        LEFT JOIN EDW_PREPROD.cognos.att_alae tt
            ON s.BE_CD = tt.ALAE_CD
               AND tt.end_date = '9999-12-31'
) source_data;
    

