CREATE VIEW architecture.ZHREDF00_SectionType
            AS SELECT 
			RERECD ,
			REUSQ5 ,
			RERCID ,
			REREDS ,
			RERESD ,
			REREC1 ,
			REREC2 ,
			REREF1 ,
			REREF2 ,
			REREF3 ,
			REREF4  FROM AW_SRC.genius.ZHREDF00_SectionType (NOLOCK) WHERE deleted_from_source IS NULL

