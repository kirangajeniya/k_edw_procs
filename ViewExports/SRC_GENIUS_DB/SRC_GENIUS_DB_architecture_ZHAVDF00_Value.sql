CREATE VIEW architecture.ZHAVDF00_Value
            AS SELECT 
			AVVLCD ,
			AVAVCD ,
			AVUSQ5 ,
			AVRCID ,
			AVAVDS ,
			AVAVSD ,
			AVAVC1 ,
			AVAVC2 ,
			AVAVF1 ,
			AVAVF2 ,
			AVAVF3 ,
			AVAVF4  FROM AW_SRC.genius.ZHAVDF00_Value (NOLOCK) WHERE deleted_from_source IS NULL

