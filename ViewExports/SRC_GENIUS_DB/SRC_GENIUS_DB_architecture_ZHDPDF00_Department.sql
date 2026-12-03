CREATE VIEW architecture.ZHDPDF00_Department
            AS SELECT 
			DPDPCD ,
			DPUSQ5 ,
			DPRCID ,
			DPDPDS ,
			DPDPSD ,
			DPDPC1 ,
			DPDPC2 ,
			DPDPF1 ,
			DPDPF2 ,
			DPDPF3 ,
			DPDPF4 ,
			DPDP01 ,
			DPDP02 ,
			DPDP03 ,
			DPDP04  FROM AW_SRC.genius.ZHDPDF00_Department (NOLOCK) WHERE deleted_from_source IS NULL

