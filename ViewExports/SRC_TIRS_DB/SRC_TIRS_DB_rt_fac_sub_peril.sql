CREATE VIEW rt.fac_sub_peril
            AS SELECT 
			sub_peril_key ,
			peril_cd ,
			submis_key ,
			touch_id ,
			touch_dt ,
			inc_exc_flg  FROM AW_SRC.tirs.fac_sub_peril

