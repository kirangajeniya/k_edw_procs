CREATE VIEW architecture.ZNNUDF00_NameUsage
            AS SELECT 
			NUNACD ,
			NUNUCD ,
			NUADCD ,
			NUNQSQ ,
			NUU1CD ,
			NUU2CD ,
			NUCOCD ,
			NULECD ,
			NUACID ,
			NUSBCD  FROM AW_SRC.genius.ZNNUDF00_NameUsage (NOLOCK) WHERE deleted_from_source IS NULL

