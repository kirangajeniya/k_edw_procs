CREATE VIEW rt.xrf_settle_curr
            AS SELECT 
			touch_id ,
			touch_dt ,
			rpt_ofc_cd ,
			settl_curr_cd  FROM AW_SRC.tirs.xrf_settle_curr

