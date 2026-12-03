CREATE VIEW architecture.ZHKTDF00_CoverageType
            AS SELECT 
			KTCTCC ,
			KTCTCO ,
			KTUSQ1 ,
			KTRCID ,
			KTCTSN ,
			KTCTLN ,
			KTCTH1 ,
			KTCTH2 ,
			KTCTN1 ,
			KTCTN2 ,
			KTCTN3 ,
			KTCTN4  FROM AW_SRC.genius.ZHKTDF00_CoverageType (NOLOCK) WHERE deleted_from_source IS NULL

