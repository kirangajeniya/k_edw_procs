CREATE VIEW architecture.ZNADDF00_PostalAddress
            AS SELECT 
			ADADCD ,
			ADADL1 ,
			ADADL2 ,
			ADADL3 ,
			ADADL4 ,
			ADADL5 ,
			ADQIAZ ,
			ADTEA2 ,
			ADQJAZ ,
			ADHFAZ ,
			ADHXAZ ,
			ADMLA2  FROM AW_SRC.genius.ZNADDF00_PostalAddress (NOLOCK) WHERE deleted_from_source IS NULL

