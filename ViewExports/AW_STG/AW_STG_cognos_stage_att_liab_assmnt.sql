
CREATE VIEW cognos.stage_att_liab_assmnt
AS

SELECT ISNULL(be_id, ROW_NUMBER() OVER (ORDER BY row_key)) AS be_id,
       BE_CD,
       BE_NAME,
       LOWER(CONVERT(VARCHAR(256),
                        HASHBYTES('sha2_256',
                                     CONCAT_WS(CHAR(7),
                                                  ISNULL(be_name, CHAR(2)),
                                                  CAST(ISNULL(BE_CD, CHAR(2)) AS VARCHAR(255))
                                              )),2)) AS hash_value
FROM
(
    SELECT DISTINCT
           tt.be_id AS be_id,
           tt.LIAB_ASSMNT_CD AS row_key,
           s.BE_CD,
           s.BE_NAME
    FROM AW_STG.kalido.att_liab_assmnt s
        LEFT JOIN EDW_PREPROD.cognos.att_liab_assmnt tt
            ON s.be_cd = tt.LIAB_ASSMNT_CD
               AND tt.end_date = '9999-12-31'
) source_data;
    

