CREATE VIEW rt.xrf_journal_type
            AS SELECT 
			journal_type_key ,
			touch_id ,
			touch_dt ,
			journal_type_cd ,
			journal_type_desc ,
			status_flg  FROM AW_SRC.tirs.xrf_journal_type

