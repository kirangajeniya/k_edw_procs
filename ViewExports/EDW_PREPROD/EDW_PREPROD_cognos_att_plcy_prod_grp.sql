
CREATE VIEW cognos.att_plcy_prod_grp
AS
    SELECT  a.att_prod_grp_key ,
            a.be_id ,
            a.prod_grp_cd ,
            a.be_name ,
            a.start_date ,
            a.end_date ,
            a.insert_batch_key ,
            a.modify_batch_key ,
            a.update_mpd ,
            a.hash_value ,
            a.old_be_id ,
            CASE WHEN a.prod_grp_cd = 'NOOID' THEN '$NOOID'
                 ELSE b.BE_ID
            END AS old_plcy_prod_grp_be_id
    FROM    cognos.ATT_PROD_GRP a
            LEFT JOIN dbo.ATT_PLCY_PROD_GRP b ON a.prod_grp_cd = b.PLCY_PROD_GRP_CD COLLATE DATABASE_DEFAULT
                                                 AND b.END_DATE = '9999-12-31'

