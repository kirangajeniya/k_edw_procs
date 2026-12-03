CREATE VIEW architecture.ZHRTDF00_MasterStatus
            AS SELECT 
			RTSSCD ,
			RTUSQ6 ,
			RTRCID ,
			RTSSDS ,
			RTSSSD ,
			RTSSC1 ,
			RTSSC2 ,
			RTINS1 ,
			RTINS2 ,
			RTSSF1 ,
			RTSSF2 ,
			RTSSF3 ,
			RTSSF4  FROM AW_SRC.genius.ZHRTDF00_MasterStatus (NOLOCK) WHERE deleted_from_source IS NULL

