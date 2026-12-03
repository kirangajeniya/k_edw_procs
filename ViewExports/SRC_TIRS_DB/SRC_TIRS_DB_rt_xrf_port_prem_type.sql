CREATE VIEW rt.xrf_port_prem_type
            AS SELECT 
			prem_port_type ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_port_prem_type

