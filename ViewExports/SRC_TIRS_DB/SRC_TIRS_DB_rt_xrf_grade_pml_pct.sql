CREATE VIEW rt.xrf_grade_pml_pct
            AS SELECT 
			peril_key ,
			touch_id ,
			touch_dt ,
			pml_pct ,
			grade ,
			status_flg  FROM AW_SRC.tirs.xrf_grade_pml_pct

