CREATE VIEW cognos.att_plcy_prod_sect
AS
    SELECT  a.att_sect_key ,
            a.be_id ,
            a.sect_cd ,
            a.be_name ,
            a.start_date ,
            a.end_date ,
            a.insert_batch_key ,
            a.modify_batch_key ,
            a.update_mpd ,
            a.hash_value ,
            a.old_be_id ,
            CASE WHEN a.sect_cd = 'NOOID' THEN '$NOOID'
                 ELSE b.be_id
            END AS old_plcy_sect_be_id
    FROM    cognos.ATT_SECT a
            LEFT JOIN dbo.att_plcy_prod_sect b ON a.sect_cd = b.PLCY_PROD_SECT_CD COLLATE DATABASE_DEFAULT
                                                  AND b.END_DATE = '9999-12-31'
