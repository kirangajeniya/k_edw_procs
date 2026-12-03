CREATE VIEW rt.fac_slip_coverage
            AS SELECT 
			slip_coverage_key ,
			slip_key ,
			cover_cd ,
			touch_id ,
			trty_key ,
			touch_dt  FROM AW_SRC.tirs.fac_slip_coverage

