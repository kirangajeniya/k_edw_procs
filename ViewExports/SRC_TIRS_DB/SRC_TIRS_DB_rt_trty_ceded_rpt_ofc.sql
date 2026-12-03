CREATE VIEW rt.trty_ceded_rpt_ofc
            AS SELECT 
			ceded_rpt_ofc_key ,
			trty_key ,
			touch_id ,
			touch_dt ,
			rpt_ofc_pct ,
			rpt_ofc_cd  FROM AW_SRC.tirs.trty_ceded_rpt_ofc

