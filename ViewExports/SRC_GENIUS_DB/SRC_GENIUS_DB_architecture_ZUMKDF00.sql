CREATE VIEW architecture.ZUMKDF00
            AS SELECT 
			MKFMMN ,
			MKFMMS ,
			MKTMMN ,
			MKTMMS ,
			MKMLKT ,
			MKMLTT ,
			MKMLF1 ,
			MKMLF2 ,
			MKMLF3 ,
			MKMLF4 ,
			MKMLF5 ,
			MKMLF6 ,
			MKMLF7 ,
			MKMLF8 ,
			MKMLF9  FROM AW_SRC.genius.ZUMKDF00 (NOLOCK) WHERE deleted_from_source IS NULL

