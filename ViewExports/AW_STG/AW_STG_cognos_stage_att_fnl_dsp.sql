
CREATE VIEW cognos.stage_att_fnl_dsp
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
           tt.FNL_DSP_CD AS row_key,
           s.BE_CD,
           s.BE_NAME
    FROM AW_STG.kalido.att_fnl_dsp s
        LEFT JOIN EDW_PREPROD.cognos.att_fnl_dsp tt
            ON s.be_cd = tt.FNL_DSP_CD
               AND tt.end_date = '9999-12-31'
) source_data;
    

