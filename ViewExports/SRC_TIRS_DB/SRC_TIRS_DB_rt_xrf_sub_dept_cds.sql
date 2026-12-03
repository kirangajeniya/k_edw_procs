CREATE VIEW rt.xrf_sub_dept_cds
            AS SELECT 
			sub_dept_key ,
			touch_id ,
			y2k_exposure ,
			touch_dt ,
			sub_dept_nm ,
			dept_nm ,
			division_nm ,
			pro_cas_flg ,
			status_flg  FROM AW_SRC.tirs.xrf_sub_dept_cds

