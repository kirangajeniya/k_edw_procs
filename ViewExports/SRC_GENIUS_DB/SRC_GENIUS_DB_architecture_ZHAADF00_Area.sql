CREATE VIEW architecture.ZHAADF00_Area
            AS SELECT 
			AAAACD ,
			AARCID ,
			AAUSQ3 ,
			AAAAK1 ,
			AAAAK2 ,
			AAAASD ,
			AAAADS ,
			AAAIFG ,
			AAA1C@ ,
			AAA2C@ ,
			AAA3C@ ,
			AAAAF1 ,
			AAAAF2 ,
			AAAAF3 ,
			AAAAF4 ,
			AAGPFG  FROM AW_SRC.genius.ZHAADF00_Area (NOLOCK) WHERE deleted_from_source IS NULL

