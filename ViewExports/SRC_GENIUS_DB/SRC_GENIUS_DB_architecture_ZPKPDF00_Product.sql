CREATE VIEW architecture.ZPKPDF00_Product
            AS SELECT 
			KPPRCO ,
			KPKPPT ,
			KPKSSN ,
			KPKSLN ,
			KPKSC1 ,
			KPKSC2  FROM AW_SRC.genius.ZPKPDF00_Product (NOLOCK) WHERE deleted_from_source IS NULL

