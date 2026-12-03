
CREATE VIEW kalido.att_DT_LOSS_QUAL
AS

    SELECT  DT_LOSS_QUAL_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            DT_LOSS_QUAL_NAME COLLATE DATABASE_DEFAULT AS be_name
			
    FROM    edw_staging.genius.ClaimDateOfLossQual

	UNION
    SELECT  DT_LOSS_QUAL_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            DT_LOSS_QUAL_NAME COLLATE DATABASE_DEFAULT AS be_name			
    FROM    edw_staging.ebao.ClaimDateOfLossQual
    
	UNION
    SELECT  DT_LOSS_QUAL_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            DT_LOSS_QUAL_NAME COLLATE DATABASE_DEFAULT AS be_name			
    FROM    edw_staging.ebao_na.ClaimDateOfLossQual
	
	UNION
    SELECT  DT_LOSS_QUAL_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            DT_LOSS_QUAL_NAME COLLATE DATABASE_DEFAULT AS be_name			
    FROM    edw_staging.ebao_emeac.ClaimDateOfLossQual; 

