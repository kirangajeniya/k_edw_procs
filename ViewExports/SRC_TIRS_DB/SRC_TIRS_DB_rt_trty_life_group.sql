CREATE VIEW rt.trty_life_group
            AS SELECT 
			trty_key ,
			average_age ,
			no_of_lives ,
			touch_id ,
			touch_dt ,
			avg_sum_assured ,
			free_cover_limit ,
			full_uw_limit ,
			gross_rate_per_mil ,
			limited_uw_limit ,
			net_rate_per_mil ,
			occupational_class ,
			rating_cd  FROM AW_SRC.tirs.trty_life_group

