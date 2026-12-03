CREATE VIEW architecture.ZACADF00_CurrencyCode
            AS SELECT 
			CACNCD ,
			CACUCD ,
			CAT1TX ,
			CAT8TX ,
			CAM1NA ,
			CAM2NA ,
			CAGQF1 ,
			CAX647 ,
			CANENB ,
			CAB348 ,
			CAPGCD ,
			CAOSCD  FROM AW_SRC.genius.ZACADF00_CurrencyCode (NOLOCK) WHERE deleted_from_source IS NULL

