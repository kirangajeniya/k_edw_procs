CREATE VIEW architecture.ZUCDDF00
            AS SELECT 
			CDMANU ,
			CDMASE ,
			CDRKRS ,
			CDSDSQ ,
			CDCVSQ ,
			CDCDCT  FROM AW_SRC.genius.ZUCDDF00 (NOLOCK) WHERE deleted_from_source IS NULL

