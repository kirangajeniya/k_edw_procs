CREATE VIEW cognos.att_plcy_prod_dept
AS
    SELECT  a.att_prod_dept_key ,
            a.be_id ,
            a.prod_dept_cd ,
            a.be_name ,
            a.start_date ,
            a.end_date ,
            a.insert_batch_key ,
            a.modify_batch_key ,
            a.update_mpd ,
            a.hash_value ,
            a.old_be_id ,
            CASE WHEN a.prod_dept_cd = 'NOOID' THEN '$NOOID'
                 ELSE b.be_id
            END AS old_plcy_prod_dept_be_id
    FROM    cognos.att_prod_dept a
            LEFT JOIN dbo.ATT_PLCY_PROD_DEPT b ON a.prod_dept_cd = b.PLCY_prod_dept_CD COLLATE DATABASE_DEFAULT
                                                  AND b.END_DATE = '9999-12-31'
