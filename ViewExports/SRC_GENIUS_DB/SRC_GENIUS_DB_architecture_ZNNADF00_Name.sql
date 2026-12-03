CREATE VIEW architecture.ZNNADF00_Name
            AS SELECT 
			NANACD ,
			NANRGU ,
			NARCID ,
			NANANM ,
			NANAFG  FROM AW_SRC.genius.ZNNADF00_Name (NOLOCK) WHERE deleted_from_source IS NULL

