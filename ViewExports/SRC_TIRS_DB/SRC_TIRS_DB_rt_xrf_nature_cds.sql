CREATE VIEW rt.xrf_nature_cds
            AS SELECT 
			nature_cd ,
			nature_group_key ,
			nature_group2_key ,
			touch_dt ,
			desc_txt ,
			status_flg ,
			touch_id  FROM AW_SRC.tirs.xrf_nature_cds

