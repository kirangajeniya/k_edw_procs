CREATE VIEW rt.xrf_cat
            AS SELECT 
			cat_key ,
			touch_id ,
			touch_dt ,
			cat_iso_cd ,
			cat_lunco_cd ,
			cat_nm ,
			cat_desc ,
			cat_yr ,
			cat_from_dt ,
			cat_to_dt  FROM AW_SRC.tirs.xrf_cat

