CREATE VIEW rt.fac_clearance
            AS SELECT 
			clr_key ,
			touch_id ,
			touch_dt ,
			full_name ,
			phonetic_cd ,
			pro_cas_flg  FROM AW_SRC.tirs.fac_clearance

