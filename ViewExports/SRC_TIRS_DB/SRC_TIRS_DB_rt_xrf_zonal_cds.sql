CREATE VIEW rt.xrf_zonal_cds
            AS SELECT 
			zn_key ,
			zn_hier_level ,
			zn_subset_of ,
			touch_id ,
			touch_dt ,
			pml_pct ,
			zn_nm ,
			status_flg  FROM AW_SRC.tirs.xrf_zonal_cds

