CREATE VIEW rt.xrf_county_cds
            AS SELECT 
			county_cd ,
			state_cd ,
			touch_id ,
			touch_dt ,
			catzone ,
			desc_txt ,
			equake_flg ,
			flood_flg ,
			status_flg ,
			wstorm_flg  FROM AW_SRC.tirs.xrf_county_cds

