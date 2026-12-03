CREATE VIEW architecture.ZUDGDF00_DeductionGroup
            AS SELECT 
			DGMANU ,
			DGMASE ,
			DGDGSQ ,
			DGDGNG ,
			DGDGNM ,
			DGPRCO ,
			DGKPSQ ,
			DGKKGC  FROM AW_SRC.genius.ZUDGDF00_DeductionGroup (NOLOCK) WHERE deleted_from_source IS NULL

