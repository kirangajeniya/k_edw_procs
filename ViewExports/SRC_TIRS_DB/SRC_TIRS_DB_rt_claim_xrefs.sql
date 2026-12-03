CREATE VIEW rt.claim_xrefs
            AS SELECT 
			clm_key ,
			clm_group_key ,
			touch_id ,
			touch_dt  FROM AW_SRC.tirs.claim_xrefs

