CREATE VIEW rt.trty_life_benefits
            AS SELECT 
			life_benefits_key ,
			benefit_cd ,
			touch_id ,
			trty_key ,
			touch_dt ,
			cover_per_life ,
			net_rate_per_mil  FROM AW_SRC.tirs.trty_life_benefits

