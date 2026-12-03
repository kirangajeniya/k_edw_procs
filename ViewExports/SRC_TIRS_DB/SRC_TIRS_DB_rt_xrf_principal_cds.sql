CREATE VIEW rt.xrf_principal_cds
            AS SELECT 
			principal_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg ,
			type_cd  FROM AW_SRC.tirs.xrf_principal_cds

