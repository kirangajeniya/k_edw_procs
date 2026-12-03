CREATE VIEW architecture.ZUDVDF00_DeductionGroupVersion
            AS SELECT 
			DVMANU ,
			DVMASE ,
			DVDGSQ ,
			DVDGVS ,
			DVDVSD ,
			DVDVED ,
			DVDGMS  FROM AW_SRC.genius.ZUDVDF00_DeductionGroupVersion (NOLOCK) WHERE deleted_from_source IS NULL

