

CREATE VIEW [architecture].[ZUIEDF00]
            AS SELECT 
			IEMANU, 
			IEMASE, 
			IEIESG, 
			IER1PR, 
			IEIEPT, 
			IEIEF1, 
			IEIEF2, 
			IEIEF3, 
			IEIEF4
			  FROM AW_SRC.genius.ZUIEDF00 (NOLOCK) WHERE deleted_from_source IS NULL



