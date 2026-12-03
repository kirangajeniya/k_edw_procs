CREATE VIEW architecture.ZNNZDF00_NametoAddress
            AS SELECT 
			NZNACD ,
			NZADCD ,
			NZNASQ ,
			NZADFG ,
			NZAU01 ,
			NZNM01 ,
			NZNM02 ,
			NZNM03 ,
			NZNM04 ,
			NZNM05 ,
			NZNM06 ,
			NZNM07 ,
			NZNM08  FROM AW_SRC.genius.ZNNZDF00_NametoAddress (NOLOCK) WHERE deleted_from_source IS NULL

