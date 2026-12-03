CREATE VIEW rt.xrf_sunset_clause
            AS SELECT 
			sunset_clause_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_sunset_clause

