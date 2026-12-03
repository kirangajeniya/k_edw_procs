
CREATE VIEW [architecture].[ZUIFDF00]
            AS SELECT 
				IFMANU, 
				IFMASE, 
				IFIESG, 
				IFIFNM, 
				IFDUDT, 
				IFIFFD, 
				IFIFTD, 
				IFIFSP, 
				IFIFF1, 
				IFIFF2, 
				IFIFF3, 
				IFIFF4, 
				IFIFF5, 
				IFIFF6, 
				IFCTDD, 
				IFIDS1, 
				IFIDS2, 
				IFIDS3
			  FROM AW_SRC.genius.ZUIFDF00 (NOLOCK) WHERE deleted_from_source IS NULL



