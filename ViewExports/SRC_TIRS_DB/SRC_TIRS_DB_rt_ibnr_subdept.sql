CREATE VIEW rt.ibnr_subdept
            AS SELECT 
			cnty_subdept_key ,
			country_cd ,
			subdept_key ,
			touch_id ,
			touch_dt ,
			comments  FROM AW_SRC.tirs.ibnr_subdept

