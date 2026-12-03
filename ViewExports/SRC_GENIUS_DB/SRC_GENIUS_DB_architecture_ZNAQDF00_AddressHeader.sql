CREATE VIEW architecture.ZNAQDF00_AddressHeader
            AS SELECT 
			AQADCD ,
			AQNRGU ,
			AQADLC ,
			AQA1CD ,
			AQA2CD ,
			AQA3CD  FROM AW_SRC.genius.ZNAQDF00_AddressHeader (NOLOCK) WHERE deleted_from_source IS NULL

