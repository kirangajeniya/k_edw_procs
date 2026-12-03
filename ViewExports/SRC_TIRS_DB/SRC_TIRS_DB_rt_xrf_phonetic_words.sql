CREATE VIEW rt.xrf_phonetic_words
            AS SELECT 
			word_cd ,
			wordtype ,
			touch_id ,
			touch_dt ,
			word ,
			status_flg  FROM AW_SRC.tirs.xrf_phonetic_words

