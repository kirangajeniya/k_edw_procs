CREATE VIEW rt.fac_sub_coverage
            AS SELECT 
			sub_cover_key ,
			cover_cd ,
			submis_key ,
			touch_id ,
			touch_dt  FROM AW_SRC.tirs.fac_sub_coverage

